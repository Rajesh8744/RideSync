import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import 'dart:async';

import '../providers/group_provider.dart';
import '../services/distance_service.dart';
import '../services/staleness_service.dart';
import '../theme/app_theme.dart';
import '../models/waypoint_model.dart';
import '../models/chat_model.dart';
import '../services/places_service.dart';
import '../services/database_service.dart';
import '../services/route_service.dart';
import 'chat_screen.dart';
import 'profile_screen.dart';
import 'hud_screen.dart';
import 'sos_screen.dart';
import 'waypoint_planner_screen.dart';
import '../widgets/map/member_status_panel.dart';
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _MapScreenState createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  BitmapDescriptor? _markerIcon;
  BitmapDescriptor? _stoppedIcon;
  BitmapDescriptor? _fuelIcon;
  BitmapDescriptor? _waypointIcon;
  LatLng? _lastCameraPos;

  final Map<String, List<LatLng>> _destRoutes = {};
  final Map<String, String> _lastRouteHash = {};
  final Map<String, List<LatLng>> _meToRiderRoutes = {};
  final Map<String, LatLng> _lastRiderReq = {};

  Timer? _stalenessTimer;
  bool _sosScreenShown = false;

  // Feature 8: Fuel Finder
  bool _showFuelStations = false;
  List<Map<String, dynamic>> _fuelStations = [];
  bool _fetchingFuelStations = false;

  @override
  void initState() {
    super.initState();
    _loadCustomIcons();

    _stalenessTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() {});
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final crashSvc = Provider.of<GroupProvider>(
        context,
        listen: false,
      ).crashService;
      crashSvc.addListener(_onCrashStateChanged);
    });
  }

  void _onCrashStateChanged() {
    final crashSvc = Provider.of<GroupProvider>(
      context,
      listen: false,
    ).crashService;
    if (crashSvc.isCrashDetected && !_sosScreenShown) {
      _sosScreenShown = true;
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const SosScreen()))
          .then((_) => _sosScreenShown = false);
    }
  }

  @override
  void dispose() {
    _stalenessTimer?.cancel();
    final crashSvc = Provider.of<GroupProvider>(
      context,
      listen: false,
    ).crashService;
    crashSvc.removeListener(_onCrashStateChanged);
    super.dispose();
  }

  void _loadCustomIcons() async {
    _markerIcon = BitmapDescriptor.defaultMarkerWithHue(
      BitmapDescriptor.hueAzure,
    );
    _stoppedIcon = BitmapDescriptor.defaultMarkerWithHue(
      BitmapDescriptor.hueRed,
    );
    _fuelIcon = BitmapDescriptor.defaultMarkerWithHue(
      BitmapDescriptor.hueOrange,
    );
    _waypointIcon = BitmapDescriptor.defaultMarkerWithHue(
      BitmapDescriptor.hueYellow,
    );
    setState(() {});
  }

  void _leaveGroup(BuildContext ctx) async {
    final gp = Provider.of<GroupProvider>(ctx, listen: false);
    final navigator = Navigator.of(ctx);
    await gp.leaveGroup();
    if (!mounted) return;
    navigator.pop();
  }

  String _hashRouteReq(LatLng start, LatLng end, List<Waypoint> waypoints) {
    String h =
        '${start.latitude.toStringAsFixed(3)},${start.longitude.toStringAsFixed(3)}-';
    h +=
        '${end.latitude.toStringAsFixed(3)},${end.longitude.toStringAsFixed(3)}-';
    h += waypoints.map((w) => w.id).join('-');
    return h;
  }

  void _fetchDestRoute(
    String userId,
    LatLng start,
    LatLng end,
    List<Waypoint> waypoints,
  ) async {
    final hash = _hashRouteReq(start, end, waypoints);
    if (_lastRouteHash[userId] == hash) return;
    _lastRouteHash[userId] = hash;

    final points = await RouteService.fetchRoute(start: start, end: end, waypoints: waypoints);
    if (points != null && mounted) {
      setState(() => _destRoutes[userId] = points);
    }
  }

  void _fetchRiderRoute(String userId, LatLng start, LatLng end) async {
    final last = _lastRiderReq[userId];
    if (last != null &&
        Geolocator.distanceBetween(
              end.latitude,
              end.longitude,
              last.latitude,
              last.longitude,
            ) <
            50) {
      return;
    }
    _lastRiderReq[userId] = end;

    final points = await RouteService.fetchRoute(start: start, end: end);
    if (points != null && mounted) {
      setState(() => _meToRiderRoutes[userId] = points);
    }
  }

  Future<void> _fetchFuelStats(LatLng location) async {
    setState(() {
      _showFuelStations = !_showFuelStations;
    });
    if (!_showFuelStations) return;

    setState(() => _fetchingFuelStations = true);
    
    // First try finding fuel stations along route if we have one
    final gp = Provider.of<GroupProvider>(context, listen: false);
    List<Map<String, dynamic>> fs = [];
    if (_destRoutes[gp.mySessionId] != null && _destRoutes[gp.mySessionId]!.isNotEmpty) {
      fs = await PlacesService.fetchFuelStationsAlongRoute(_destRoutes[gp.mySessionId]!);
    } else {
      fs = await PlacesService.fetchNearbyFuelStations(location);
    }
    
    if (mounted) {
      setState(() {
        _fuelStations = fs;
        _fetchingFuelStations = false;
      });
    }
  }

  void _suggestFuelStop(Map<String, dynamic> station) async {
    if (!mounted) return;
    Navigator.pop(context); // close sheet
    final gp = Provider.of<GroupProvider>(context, listen: false);
    if (gp.currentGroupId == null) return;
    final msg = ChatMessage(
      id: const Uuid().v4(),
      senderId: gp.mySessionId,
      senderName: gp.myName,
      text:
          '⛽ Proposed Fuel Stop: ${station['name']} \n(Vote with reactions: 👍 or 👎)',
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    await DatabaseService().sendMessage(gp.currentGroupId!, msg);
    if (!mounted) return;

    // Also auto-add as a waypoint proposal
    final wp = Waypoint(
      id: const Uuid().v4(),
      name: station['name'],
      lat: station['lat'],
      lng: station['lng'],
      type: 'fuel',
      arrivals: {},
    );
    await DatabaseService().addWaypoint(gp.currentGroupId!, wp);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fuel stop suggested in chat & waypoints!'),
        backgroundColor: Colors.orange,
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final gp = Provider.of<GroupProvider>(context);

    if (gp.myPosition == null || gp.currentGroup == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final myLoc = gp.myPosition!;
    final myLatLng = LatLng(myLoc.latitude, myLoc.longitude);
    final CameraPosition initialCameraPosition = CameraPosition(
      target: myLatLng,
      zoom: 16,
    );

    if (_controller.isCompleted) {
      final newPos = LatLng(myLoc.latitude, myLoc.longitude);
      if (_lastCameraPos == null ||
          (newPos.latitude - _lastCameraPos!.latitude).abs() > 0.00005 ||
          (newPos.longitude - _lastCameraPos!.longitude).abs() > 0.00005) {
        _lastCameraPos = newPos;
        _controller.future.then(
          (c) => c.animateCamera(CameraUpdate.newLatLng(newPos)),
        );
      }
    }

    Set<Marker> markers = {};
    Set<Polyline> polylines = {};
    Set<Circle> circles = {};
    List<Widget> memberListCards = [];

    // Feature 5 Waypoints rendering
    for (var wp in gp.currentGroup!.waypoints) {
      markers.add(
        Marker(
          markerId: MarkerId('wp_${wp.id}'),
          position: LatLng(wp.lat, wp.lng),
          icon:
              _waypointIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
          infoWindow: InfoWindow(
            title: '📍 ${wp.name}',
            snippet: 'Type: ${wp.type}',
          ),
        ),
      );
    }

    bool hasDestination =
        gp.currentGroup!.destinationLat != null &&
        gp.currentGroup!.destinationLng != null;
    LatLng? destLatLng;
    if (hasDestination) {
      destLatLng = LatLng(
        gp.currentGroup!.destinationLat!,
        gp.currentGroup!.destinationLng!,
      );
      markers.add(
        Marker(
          markerId: const MarkerId('destination'),
          position: destLatLng,
          infoWindow: InfoWindow(
            title: 'Destination',
            snippet: gp.currentGroup!.destinationName ?? '',
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueMagenta,
          ),
          zIndexInt: 0,
        ),
      );
      polylines.add(
        Polyline(
          polylineId: const PolylineId('line_me_dest'),
          points: _destRoutes[gp.mySessionId] ?? [myLatLng, destLatLng],
          color: Colors.blueAccent,
          width: 4,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
        ),
      );
      _fetchDestRoute(
        gp.mySessionId,
        myLatLng,
        destLatLng,
        gp.currentGroup!.waypoints,
      );
    }

    final bool hasEmergency = gp.currentGroup!.members.values.any(
      (u) => u.status == 'emergency',
    );


    // Feature 8 Fuel Markers
    if (_showFuelStations) {
      for (var fs in _fuelStations) {
        markers.add(
          Marker(
            markerId: MarkerId(fs['id']),
            position: LatLng(fs['lat'], fs['lng']),
            icon:
                _fuelIcon ??
                BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueOrange,
                ),
            infoWindow: InfoWindow(title: fs['name'], snippet: fs['address']),
            onTap: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.grey[900],
                builder: (ctx) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '⛽ ${fs['name']}',
                        style: const TextStyle(
                          color: Colors.orange,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        fs['address'],
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                          ),
                          onPressed: () => _suggestFuelStop(fs),
                          child: const Text(
                            'Suggest This Stop to Group',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      }
    }


    // Member loop
    gp.currentGroup!.members.forEach((userId, userModel) {
      bool isMe = userId == gp.mySessionId;
      final double opacity = StalenessService.getMarkerOpacity(
        userModel.timestamp,
      );

      String snippetText = isMe ? 'You' : userModel.status;
      if (userModel.status == 'emergency') snippetText = '🚨 EMERGENCY';
      // Feature 7
      if (userModel.isDetoured) snippetText += ' 🔀 DETOURED';

      markers.add(
        Marker(
          markerId: MarkerId(userId),
          position: LatLng(userModel.latitude, userModel.longitude),
          infoWindow: InfoWindow(title: userModel.name, snippet: snippetText),
          icon: userModel.status == 'stopped' || userModel.status == 'emergency'
              ? _stoppedIcon ?? BitmapDescriptor.defaultMarker
              : _markerIcon ?? BitmapDescriptor.defaultMarker,
          zIndexInt: isMe ? 2 : 1,
          alpha: opacity,
        ),
      );

      if (!isMe) {
        final friendLatLng = LatLng(userModel.latitude, userModel.longitude);
        polylines.add(
          Polyline(
            polylineId: PolylineId('line_$userId'),
            points: _meToRiderRoutes[userId] ?? [myLatLng, friendLatLng],
            color: Colors.orangeAccent,
            width: 3,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
            geodesic: true,
          ),
        );
        _fetchRiderRoute(userId, myLatLng, friendLatLng);

        if (hasDestination) {
          polylines.add(
            Polyline(
              polylineId: PolylineId('line_dest_$userId'),
              points: _destRoutes[userId] ?? [friendLatLng, destLatLng!],
              color: Colors.lightBlue,
              width: 2,
            ),
          );
          _fetchDestRoute(
            userId,
            friendLatLng,
            destLatLng!,
            gp.currentGroup!.waypoints,
          );
        }

        String relation = DistanceService.getRelativePosition(
          myLoc,
          userModel.latitude,
          userModel.longitude,
        );
        String riderDestDist = '';
        if (hasDestination) {
          double d = Geolocator.distanceBetween(
            userModel.latitude,
            userModel.longitude,
            destLatLng!.latitude,
            destLatLng.longitude,
          );
          riderDestDist = 'To Dest: ${DistanceService.getDistanceString(d)}';
        }

        final signalStatus = StalenessService.getSignalStatus(
          userModel.timestamp,
        );
        final signalColor = StalenessService.getSignalColor(signalStatus);

        memberListCards.add(
          Tooltip(
            message: StalenessService.secondsSinceLabel(userModel.timestamp),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: userModel.status == 'emergency'
                    ? Colors.red.withValues(alpha: 0.25)
                    : userModel.status == 'stopped'
                    ? Colors.red.withValues(alpha: 0.2)
                    : Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: userModel.status == 'emergency'
                      ? Colors.redAccent
                      : userModel.status == 'stopped'
                      ? Colors.redAccent
                      : (userModel.isDetoured
                            ? Colors.orangeAccent
                            : Colors.white12),
                ),
              ),
              child: ListTile(
                leading: Stack(
                  children: [
                    CircleAvatar(
                      backgroundColor:
                          userModel.status == 'stopped' ||
                              userModel.status == 'emergency'
                          ? Colors.redAccent.withValues(alpha: 0.3)
                          : Colors.cyanAccent.withValues(alpha: 0.2),
                      child: Icon(
                        Icons.motorcycle,
                        color:
                            userModel.status == 'stopped' ||
                                userModel.status == 'emergency'
                            ? Colors.white
                            : Colors.cyanAccent,
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: signalColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black, width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
                title: Row(
                  children: [
                    Text(
                      userModel.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (userModel.isDetoured)
                      const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Icon(
                          Icons.alt_route,
                          color: Colors.orangeAccent,
                          size: 16,
                        ),
                      ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userModel.status == 'emergency'
                          ? '🚨 EMERGENCY'
                          : userModel.status == 'stopped'
                          ? '🚨 STOPPED'
                          : relation,
                      style: TextStyle(
                        fontWeight: userModel.status == 'active'
                            ? FontWeight.normal
                            : FontWeight.bold,
                        color: userModel.status == 'active'
                            ? Colors.white60
                            : Colors.redAccent,
                      ),
                    ),
                    if (hasDestination && userModel.status == 'active')
                      Text(
                        riderDestDist,
                        style: const TextStyle(
                          color: Colors.blueAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    if (userModel.isDetoured)
                      const Text(
                        'Off Route',
                        style: TextStyle(
                          color: Colors.orangeAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    });

    // Current user's own status lookup for detour Rejoing button
    final bool amIDetoured =
        gp.currentGroup!.members[gp.mySessionId]?.isDetoured == true;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              '${gp.currentGroup!.name}  •  ${gp.currentGroupId}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
                fontSize: 14,
              ),
            ),
            if (hasDestination)
              Text(
                'To Dest: ${DistanceService.getDistanceString(Geolocator.distanceBetween(myLoc.latitude, myLoc.longitude, destLatLng!.latitude, destLatLng.longitude))}',
                style: const TextStyle(
                  color: Colors.blueAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        backgroundColor: Colors.black.withValues(alpha: 0.5),
        elevation: 0,
        actions: [
          // Feature 8 Fuel Finder
          IconButton(
            icon: _fetchingFuelStations 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.orange, strokeWidth: 2))
                : Icon(
                    Icons.local_gas_station,
                    color: _showFuelStations ? Colors.orange : Colors.white38,
                  ),
            tooltip: 'Find Fuel',
            onPressed: () => _fetchFuelStats(myLatLng),
          ),
          IconButton(
            icon: const Icon(Icons.dashboard, color: Colors.cyanAccent),
            tooltip: 'HUD Mode',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HudScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.person, color: Colors.cyanAccent),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.exit_to_app, color: Colors.cyanAccent),
            onPressed: () => _leaveGroup(context),
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: initialCameraPosition,
            onMapCreated: (controller) {
              _controller.complete(controller);
            },
            markers: markers,
            polylines: polylines,
            circles: circles,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            compassEnabled: true,
          ),

          // Action Buttons
          Positioned(
            top: 100,
            right: 16,
            child: Column(
              children: [
                FloatingActionButton(
                  heroTag: 'chat_btn',
                  mini: true,
                  backgroundColor: Colors.black.withValues(alpha: 0.7),
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const ChatSheet(),
                  ),
                  child: const Icon(Icons.chat, color: Colors.cyanAccent),
                ),
                const SizedBox(height: 12),
                // Feature 5 Waypoint Planner
                FloatingActionButton(
                  heroTag: 'wp_btn',
                  mini: true,
                  backgroundColor: Colors.black.withValues(alpha: 0.7),
                  child: const Icon(
                    Icons.add_location_alt,
                    color: Colors.yellowAccent,
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const WaypointPlannerScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),



          if (hasEmergency)
            Positioned(
              top: 100,
              left: 16,
              right: 70,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '🚨 EMERGENCY! Rider crashed!',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),



          // Bottom panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: MemberStatusPanel(
              amIDetoured: amIDetoured,
              memberListCards: memberListCards,
            ),
          ),
        ],
      ),
    );
  }
}
