import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import '../models/group_model.dart';
import '../models/user_model.dart';
import '../models/chat_model.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';
import '../services/crash_detection_service.dart';
import '../services/audio_hud_service.dart';
import '../services/foreground_task_handler.dart';
import 'package:geocoding/geocoding.dart';
import 'package:uuid/uuid.dart';

class GroupProvider with ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  final LocationService _locService = LocationService();
  final CrashDetectionService crashService = CrashDetectionService();
  final AudioHudService audioService = AudioHudService();
  final Battery _battery = Battery();

  String? _currentGroupId;
  GroupModel? _currentGroup;
  Position? _myPosition;
  String _myStatus = 'active';
  StreamSubscription? _groupSub;
  StreamSubscription? _locSub;

  String _mySessionId = '';
  String _myName = '';
  List<Map<String, String>> _recentGroups = [];

  // Feature 3 — Low Battery
  bool hasBroadcastLowBattery = false;
  Timer? _batteryTimer;

  // Ride start time for recording
  int? _rideStartTime;
  double? _rideStartLat;
  double? _rideStartLng;

  // Feature 7 — Detour Tracking
  bool _isDetoured = false;
  DateTime? _detourStartTime;

  String? get currentGroupId => _currentGroupId;
  GroupModel? get currentGroup => _currentGroup;
  Position? get myPosition => _myPosition;
  String get myStatus => _myStatus;
  String get mySessionId => _mySessionId;
  String get myName => _myName;
  List<Map<String, String>> get recentGroups => _recentGroups;
  bool get isReady => _mySessionId.isNotEmpty;

  // ──────────────────────────────────────────────
  // Session init
  // ──────────────────────────────────────────────
  Future<bool> initSession({
    required String uid,
    required String displayName,
  }) async {
    _mySessionId = uid;
    _myName = displayName.isNotEmpty ? displayName : 'Rider';

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sessionId', _mySessionId);
    await prefs.setString('name', _myName);

    List<String> savedRecents = prefs.getStringList('recentGroups') ?? [];
    _recentGroups = savedRecents.map((item) {
      final parts = item.split('|');
      return {
        'id': parts.isNotEmpty ? parts[0] : '',
        'name': parts.length > 1 ? parts[1] : 'Unknown Convoy',
      };
    }).toList();
    notifyListeners();

    // Load mute preference for AudioHUD
    final muted = prefs.getBool('audioHudMuted') ?? false;
    audioService.setMuted(muted);

    String? savedGroupId = prefs.getString('activeGroupId');
    if (savedGroupId != null) {
      bool success = await joinGroup(savedGroupId);
      return success;
    }
    return false;
  }

  Future<void> _addToRecents(String id, String name) async {
    _recentGroups.removeWhere((g) => g['id'] == id);
    _recentGroups.insert(0, {'id': id, 'name': name});
    if (_recentGroups.length > 5) _recentGroups = _recentGroups.sublist(0, 5);
    final prefs = await SharedPreferences.getInstance();
    List<String> encoded = _recentGroups
        .map((g) => '${g['id']}|${g['name']}')
        .toList();
    await prefs.setStringList('recentGroups', encoded);
    notifyListeners();
  }

  // ──────────────────────────────────────────────
  // Create / Join
  // ──────────────────────────────────────────────
  Future<bool> createGroup(String groupName, {String? destination}) async {
    UserModel me = UserModel(
      id: _mySessionId,
      name: _myName,
      latitude: 0.0,
      longitude: 0.0,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      status: _myStatus,
    );

    String? destName;
    double? destLat, destLng;
    if (destination != null && destination.trim().isNotEmpty) {
      try {
        List<Location> locations = await locationFromAddress(destination);
        if (locations.isNotEmpty) {
          destName = destination;
          destLat = locations.first.latitude;
          destLng = locations.first.longitude;
        }
      } catch (e) {
        debugPrint('Geocoding error: $e');
      }
    }

    _currentGroupId = await _dbService.createGroup(
      groupName,
      me,
      destName: destName,
      destLat: destLat,
      destLng: destLng,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('activeGroupId', _currentGroupId!);
    await _addToRecents(_currentGroupId!, groupName);
    _listenToGroupState();
    notifyListeners();
    return true;
  }

  Future<bool> joinGroup(String groupId) async {
    String? groupName = await _dbService.getGroupName(groupId);
    if (groupName == null) return false;

    UserModel me = UserModel(
      id: _mySessionId,
      name: _myName,
      latitude: 0.0,
      longitude: 0.0,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      status: _myStatus,
    );

    await _dbService.joinGroup(groupId, me);
    _currentGroupId = groupId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('activeGroupId', _currentGroupId!);
    await _addToRecents(groupId, groupName);
    _listenToGroupState();
    notifyListeners();
    return true;
  }

  // ──────────────────────────────────────────────
  // Ride Init (Feature 1, 3, 13, 14, 15)
  // ──────────────────────────────────────────────
  Future<bool> initializeRide() async {
    bool hasLocation = await _locService.checkPermissions();
    if (!hasLocation) return false;

    Position? pos = await _locService.getCurrentLocation();
    if (pos == null) return false;
    _rideStartTime = DateTime.now().millisecondsSinceEpoch;
    _rideStartLat = pos.latitude;
    _rideStartLng = pos.longitude;
    _isDetoured = false;
    _detourStartTime = null;

    UserModel me = UserModel(
      id: _mySessionId,
      name: _myName,
      latitude: pos.latitude,
      longitude: pos.longitude,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      status: _myStatus,
      isDetoured: _isDetoured,
    );
    if (_currentGroupId != null) {
      await _dbService.updateUserState(_currentGroupId!, me);
    }

    // Feature 1 — Start crash detection
    await _loadEmergencyContact();
    crashService.configure(
      groupId: _currentGroupId ?? '',
      userId: _mySessionId,
      userName: _myName,
    );
    crashService.start();

    // Feature 15 — Wakelock + Foreground Task
    try {
      await WakelockPlus.enable();
    } catch (e) {
      debugPrint('[GroupProvider] Wakelock error: $e');
    }
    _startForegroundTask();

    // Feature 3 — Battery monitoring
    hasBroadcastLowBattery = false;
    _startBatteryMonitor();

    _startLocationStreaming();
    notifyListeners();
    return true;
  }

  Future<void> _loadEmergencyContact() async {
    try {
      final snap = await DatabaseService().getEmergencyPhone(_mySessionId);
      if (snap != null) {
        crashService.configure(
          groupId: _currentGroupId ?? '',
          userId: _mySessionId,
          userName: _myName,
          emergencyPhone: snap,
        );
      }
    } catch (e) {
      debugPrint('[GroupProvider] Load emergency contact error: $e');
    }
  }

  void _startForegroundTask() {
    try {
      FlutterForegroundTask.init(
        androidNotificationOptions: AndroidNotificationOptions(
          channelId: 'ridesync_channel',
          channelName: 'RideSync Active',
          channelDescription: 'Keeps GPS running during your ride',
          channelImportance: NotificationChannelImportance.LOW,
          priority: NotificationPriority.LOW,
        ),
        iosNotificationOptions: const IOSNotificationOptions(
          showNotification: true,
          playSound: false,
        ),
        foregroundTaskOptions: ForegroundTaskOptions(
          eventAction: ForegroundTaskEventAction.repeat(10000),
          autoRunOnBoot: false,
          allowWifiLock: true,
        ),
      );
      FlutterForegroundTask.startService(
        notificationTitle: 'RideSync Active',
        notificationText:
            'Convoy: ${_currentGroup?.name ?? "Unknown"} — GPS running',
        callback: startCallback,
      );
    } catch (e) {
      debugPrint('[GroupProvider] Foreground task error: $e');
    }
  }

  void _startBatteryMonitor() {
    _batteryTimer?.cancel();
    _batteryTimer = Timer.periodic(const Duration(seconds: 60), (_) async {
      if (_currentGroupId == null || hasBroadcastLowBattery) return;
      try {
        final level = await _battery.batteryLevel;
        if (level < 20) {
          hasBroadcastLowBattery = true;
          final msg = ChatMessage(
            id: const Uuid().v4(),
            senderId: 'system',
            senderName: '⚡ Battery Alert',
            text: "⚡ $_myName's battery is at $level%. Tracking may stop soon.",
            timestamp: DateTime.now().millisecondsSinceEpoch,
          );
          unawaited(_dbService.sendMessage(_currentGroupId!, msg));
          // Feature 13 — Audio announce
          audioService.announceLowBattery(_myName);
        }
      } catch (e) {
        debugPrint('[GroupProvider] Battery check error: $e');
      }
    });
  }

  // ──────────────────────────────────────────────
  // Group State Listener (Feature 13 — member changes)
  // ──────────────────────────────────────────────
  Map<String, String> _lastKnownStatuses = {};
  Set<String> _lastKnownMembers = {};

  void _listenToGroupState() {
    if (_currentGroupId == null) return;
    _groupSub?.cancel();
    _groupSub = _dbService.streamGroup(_currentGroupId!).listen((group) {
      if (group == null) return;

      // Feature 13 — detect new members & status changes
      final currentMembers = group.members.keys.toSet();
      for (final uid in currentMembers) {
        if (!_lastKnownMembers.contains(uid) && uid != _mySessionId) {
          audioService.announceRiderJoined(group.members[uid]!.name);
        }
        final newStatus = group.members[uid]?.status ?? '';
        final oldStatus = _lastKnownStatuses[uid] ?? '';
        if (newStatus == 'stopped' &&
            oldStatus != 'stopped' &&
            uid != _mySessionId) {
          audioService.announceRiderStopped(group.members[uid]!.name);
        }
        if (newStatus == 'emergency' &&
            oldStatus != 'emergency' &&
            uid != _mySessionId) {
          audioService.announceSOS(group.members[uid]!.name);
        }
        _lastKnownStatuses[uid] = newStatus;
      }
      for (final uid in _lastKnownMembers) {
        if (!currentMembers.contains(uid)) {
          final name = _currentGroup?.members[uid]?.name ?? 'A rider';
          audioService.announceRiderLeft(name);
        }
      }
      _lastKnownMembers = currentMembers;
      _currentGroup = group;
      notifyListeners();
    });
  }

  // ──────────────────────────────────────────────
  // Location Streaming (Feature 1, 13)
  // ──────────────────────────────────────────────
  double? _lastAnnouncedDistKm;

  void _startLocationStreaming() {
    _locSub?.cancel();
    _locSub = _locService.streamLocation().listen((Position position) {
      _myPosition = position;
      crashService.updateLocation(
        position.latitude,
        position.longitude,
        position.speed,
      );

      if (_currentGroupId != null) {
        final UserModel me = UserModel(
          id: _mySessionId,
          name: _myName,
          latitude: position.latitude,
          longitude: position.longitude,
          timestamp: DateTime.now().millisecondsSinceEpoch,
          status: _myStatus,
          isDetoured: _isDetoured,
        );
        unawaited(_dbService.updateUserState(_currentGroupId!, me));
      }

      // Feature 13 — Destination proximity announcement
      if (_currentGroup?.destinationLat != null) {
        final dist = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          _currentGroup!.destinationLat!,
          _currentGroup!.destinationLng!,
        );
        final distKm = dist / 1000;
        if (_lastAnnouncedDistKm == null ||
            _lastAnnouncedDistKm! > 5.0 && distKm <= 5.0) {
          audioService.announceDestinationDistance(distKm);
          _lastAnnouncedDistKm = distKm;
        } else if (_lastAnnouncedDistKm! > 1.0 && distKm <= 1.0) {
          audioService.announceDestinationDistance(distKm);
          _lastAnnouncedDistKm = distKm;
        }

        // Feature 7 — Detour check
        if (!_isDetoured && _rideStartLat != null && _rideStartLng != null) {
          final bearingToDest = Geolocator.bearingBetween(
            position.latitude,
            position.longitude,
            _currentGroup!.destinationLat!,
            _currentGroup!.destinationLng!,
          );

          double headingDeviation = (position.heading - bearingToDest).abs();
          if (headingDeviation > 180) headingDeviation = 360 - headingDeviation;

          // Simple XTE approximation: distance from start-to-dest line
          // For simplicity, we also consider if distance to dest is increasing over time
          // Here we use the specified condition: >40° deviation
          if (headingDeviation > 40.0) {
            _detourStartTime ??= DateTime.now();
            if (DateTime.now().difference(_detourStartTime!).inSeconds >= 30) {
              // Mark detoured and broadcast
              _isDetoured = true;
              final msg = ChatMessage(
                id: const Uuid().v4(),
                senderId: 'system',
                senderName: '🔀 Detour Alert',
                text: "🔀 $_myName has taken a different route.",
                timestamp: DateTime.now().millisecondsSinceEpoch,
              );
              unawaited(_dbService.sendMessage(_currentGroupId!, msg));

              // Update status
              UserModel meDetoured = UserModel(
                id: _mySessionId,
                name: _myName,
                latitude: position.latitude,
                longitude: position.longitude,
                timestamp: DateTime.now().millisecondsSinceEpoch,
                status: _myStatus,
                isDetoured: true,
              );
              unawaited(
                _dbService.updateUserState(_currentGroupId!, meDetoured),
              );
            }
          } else {
            _detourStartTime = null; // reset if back on track
          }
        }
      }

      notifyListeners();
    });
  }

  // ──────────────────────────────────────────────
  // Status toggle
  // ──────────────────────────────────────────────
  Future<void> toggleStatus() async {
    _myStatus = _myStatus == 'active' ? 'stopped' : 'active';
    if (_currentGroupId != null && _myPosition != null) {
      UserModel me = UserModel(
        id: _mySessionId,
        name: _myName,
        latitude: _myPosition!.latitude,
        longitude: _myPosition!.longitude,
        timestamp: DateTime.now().millisecondsSinceEpoch,
        status: _myStatus,
        isDetoured: _isDetoured,
      );
      await _dbService.updateUserState(_currentGroupId!, me);
    }
    notifyListeners();
  }

  // ──────────────────────────────────────────────
  // Detour Rejoin
  // ──────────────────────────────────────────────
  Future<void> rejoinRoute() async {
    _isDetoured = false;
    _detourStartTime = null;
    if (_currentGroupId != null && _myPosition != null) {
      UserModel me = UserModel(
        id: _mySessionId,
        name: _myName,
        latitude: _myPosition!.latitude,
        longitude: _myPosition!.longitude,
        timestamp: DateTime.now().millisecondsSinceEpoch,
        status: _myStatus,
        isDetoured: false,
      );
      await _dbService.updateUserState(_currentGroupId!, me);
    }
    notifyListeners();
  }

  // ──────────────────────────────────────────────
  // Leave Group (Feature 1, 15)
  // ──────────────────────────────────────────────
  Future<void> leaveGroup() async {
    // Save ride stats before leaving
    if (_currentGroupId != null && _myPosition != null && _rideStartTime != null) {
      try {
        final endTime = DateTime.now().millisecondsSinceEpoch;
        final dist = _rideStartLat != null
            ? Geolocator.distanceBetween(
                _rideStartLat!, _rideStartLng!,
                _myPosition!.latitude, _myPosition!.longitude) / 1000.0
            : 0.0;
        await _dbService.saveRideHistory(
          userId: _mySessionId,
          groupId: _currentGroupId!,
          groupName: _currentGroup?.name ?? 'Unknown',
          startTime: _rideStartTime!,
          endTime: endTime,
          distanceKm: dist,
          memberCount: _currentGroup?.members.length ?? 1,
        );
        await _dbService.setLeaderboardName(_mySessionId, _myName);
      } catch (e) {
        debugPrint('[GroupProvider] Save ride history error: $e');
      }
    }
    if (_currentGroupId != null) {
      await _dbService.leaveGroup(_currentGroupId!, _mySessionId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('activeGroupId');

    _groupSub?.cancel();
    _locSub?.cancel();
    _batteryTimer?.cancel();
    crashService.stop();

    // Feature 15 — Disable wakelock + foreground service
    try {
      await WakelockPlus.disable();
    } catch (_) {}
    try {
      await FlutterForegroundTask.stopService();
    } catch (_) {}

    _currentGroupId = null;
    _currentGroup = null;
    _myStatus = 'active';
    hasBroadcastLowBattery = false;
    _lastAnnouncedDistKm = null;
    _isDetoured = false;
    _detourStartTime = null;
    _lastKnownStatuses = {};
    _lastKnownMembers = {};
    notifyListeners();
  }

  @override
  void dispose() {
    _groupSub?.cancel();
    _locSub?.cancel();
    _batteryTimer?.cancel();
    crashService.dispose();
    audioService.dispose();
    super.dispose();
  }
}
