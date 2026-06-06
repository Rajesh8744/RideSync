import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/group_provider.dart';
import '../services/database_service.dart';
import '../models/waypoint_model.dart';
import '../services/distance_service.dart';
import '../theme/app_theme.dart';

class WaypointPlannerScreen extends StatefulWidget {
  const WaypointPlannerScreen({super.key});

  @override
  State<WaypointPlannerScreen> createState() => _WaypointPlannerScreenState();
}

class _WaypointPlannerScreenState extends State<WaypointPlannerScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final DatabaseService _dbService = DatabaseService();
  String _selectedType = 'rest';
  bool _isSearching = false;

  void _addWaypoint() async {
    if (_searchCtrl.text.isEmpty) return;
    setState(() => _isSearching = true);

    final gp = Provider.of<GroupProvider>(context, listen: false);
    if (gp.currentGroupId == null) {
      if (mounted) setState(() => _isSearching = false);
      return;
    }
    final groupId = gp.currentGroupId!;
    final name = _searchCtrl.text;

    try {
      List<Location> locations = await locationFromAddress(name);
      if (locations.isNotEmpty) {
        final loc = locations.first;
        final wp = Waypoint(
          id: const Uuid().v4(),
          name: name,
          lat: loc.latitude,
          lng: loc.longitude,
          type: _selectedType,
          arrivals: {},
        );
        await _dbService.addWaypoint(groupId, wp);
        if (mounted) _searchCtrl.clear();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not find location.', style: GoogleFonts.inter(color: AppColors.bg0)),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _removeWaypoint(String wpId) {
    final gp = Provider.of<GroupProvider>(context, listen: false);
    if (gp.currentGroupId != null) {
      _dbService.removeWaypoint(gp.currentGroupId!, wpId);
    }
  }

  void _markArrived(String wpId) {
    final gp = Provider.of<GroupProvider>(context, listen: false);
    if (gp.currentGroupId != null) {
      _dbService.markWaypointArrived(gp.currentGroupId!, wpId, gp.mySessionId);
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'fuel': return Icons.local_gas_station_rounded;
      case 'food': return Icons.restaurant_rounded;
      case 'scenic': return Icons.camera_alt_rounded;
      case 'rest':
      default: return Icons.bed_rounded;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'fuel': return AppColors.warning;
      case 'food': return AppColors.indigoLight;
      case 'scenic': return AppColors.success;
      case 'rest':
      default: return AppColors.gold;
    }
  }

  @override
  Widget build(BuildContext context) {
    final gp = Provider.of<GroupProvider>(context);
    final group = gp.currentGroup;
    final myPos = gp.myPosition;

    if (group == null) {
      return Scaffold(
        backgroundColor: AppColors.bg0,
        body: Center(
          child: Text('No active group',
            style: GoogleFonts.inter(color: AppColors.textSecondary)),
        ),
      );
    }

    final isLeader = true; // Assuming leader permission logic for now

    return Scaffold(
      backgroundColor: AppColors.bg0,
      appBar: AppBar(
        title: Text('WAYPOINTS', style: GoogleFonts.montserrat(color: AppColors.textPrimary, fontWeight: FontWeight.w800, fontSize: 16, letterSpacing: 3)),
        centerTitle: true,
        backgroundColor: AppColors.bg0,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textSecondary),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.borderSubtle),
        ),
      ),
      body: Column(
        children: [
          if (isLeader)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.bg1,
                border: Border(bottom: BorderSide(color: AppColors.borderGold)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 15),
                          decoration: InputDecoration(
                            hintText: 'Search location...',
                            hintStyle: GoogleFonts.inter(color: AppColors.textHint),
                            filled: true,
                            fillColor: AppColors.bg2,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.borderMedium)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.gold, width: 1.5)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.bg2,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderMedium),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            dropdownColor: AppColors.bg1,
                            value: _selectedType,
                            icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textSecondary),
                            style: GoogleFonts.inter(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                            items: [
                              DropdownMenuItem(value: 'rest', child: Text('🛏️ Rest')),
                              DropdownMenuItem(value: 'fuel', child: Text('⛽ Fuel')),
                              DropdownMenuItem(value: 'food', child: Text('🍔 Food')),
                              DropdownMenuItem(value: 'scenic', child: Text('📸 Scenic')),
                            ],
                            onChanged: (v) => setState(() => _selectedType = v!),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GoldButton(
                    label: 'ADD WAYPOINT',
                    icon: Icons.add_location_rounded,
                    isLoading: _isSearching,
                    onPressed: _isSearching ? null : _addWaypoint,
                  ),
                ],
              ),
            ),
          
          Expanded(
            child: group.waypoints.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.map_rounded, color: AppColors.borderGold, size: 60),
                        const SizedBox(height: 16),
                        Text('No waypoints added', style: GoogleFonts.montserrat(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: group.waypoints.length,
                    itemBuilder: (context, index) {
                      final wp = group.waypoints[index];
                      double distToWp = 0.0;
                      bool canArrive = false;
                      bool hasArrived = wp.arrivals[gp.mySessionId] == true;

                      if (myPos != null) {
                        distToWp = Geolocator.distanceBetween(myPos.latitude, myPos.longitude, wp.lat, wp.lng);
                        canArrive = distToWp <= 200; // Within 200 meters
                      }
                      
                      final typeColor = _getTypeColor(wp.type);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.bg1,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: hasArrived ? AppColors.success.withValues(alpha: 0.5) : AppColors.borderSubtle),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: typeColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(_getTypeIcon(wp.type), color: typeColor, size: 22),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(wp.name, style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                                        const SizedBox(height: 4),
                                        Text(
                                          distToWp > 0 ? '${DistanceService.getDistanceString(distToWp)} away' : 'Calculating...',
                                          style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isLeader)
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                                      onPressed: () => _removeWaypoint(wp.id),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${wp.arrivals.length}/${group.members.length} Riders Arrived',
                                    style: GoogleFonts.inter(color: AppColors.success, fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                height: 44,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: hasArrived ? AppColors.success.withValues(alpha: 0.15) : (canArrive ? AppColors.gold : AppColors.bg2),
                                    foregroundColor: hasArrived ? AppColors.success : (canArrive ? AppColors.bg0 : AppColors.textHint),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: hasArrived ? BorderSide(color: AppColors.success.withValues(alpha: 0.5)) : BorderSide.none),
                                  ),
                                  onPressed: (!hasArrived && canArrive) ? () => _markArrived(wp.id) : null,
                                  child: Text(
                                    hasArrived ? 'YOU ARRIVED' : (canArrive ? 'MARK ARRIVED' : 'TOO FAR TO CHECK IN'),
                                    style: GoogleFonts.montserrat(fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: 1),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ).animate().fadeIn(delay: Duration(milliseconds: 100 * index)).slideY(begin: 0.1, end: 0);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
