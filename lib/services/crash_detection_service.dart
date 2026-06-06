import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/chat_model.dart';
import '../services/database_service.dart';
import 'package:uuid/uuid.dart';

class CrashDetectionService with ChangeNotifier {
  static const double _crashMagnitudeThreshold = 25.0;
  static const double _minSpeedKmh = 15.0;
  static const int _countdownSeconds = 10;

  StreamSubscription? _accelSub;
  Timer? _countdownTimer;

  bool _isCrashDetected = false;
  int _countdown = _countdownSeconds;

  // Injected at runtime by GroupProvider
  String? _groupId;
  String? _userId;
  String? _userName;
  double? _currentSpeedKmh;
  double? _currentLat;
  double? _currentLng;
  String? _emergencyPhone;

  final DatabaseService _dbService = DatabaseService();

  bool get isCrashDetected => _isCrashDetected;
  int get countdown => _countdown;

  void configure({
    required String groupId,
    required String userId,
    required String userName,
    String? emergencyPhone,
  }) {
    _groupId = groupId;
    _userId = userId;
    _userName = userName;
    _emergencyPhone = emergencyPhone;
  }

  void updateLocation(double lat, double lng, double speedMs) {
    _currentLat = lat;
    _currentLng = lng;
    _currentSpeedKmh = speedMs * 3.6;
  }

  void start() {
    _accelSub?.cancel();
    _accelSub = accelerometerEventStream(
      samplingPeriod: SensorInterval.normalInterval,
    ).listen(_onAccelEvent);
    debugPrint('[CrashDetection] Started');
  }

  void stop() {
    _accelSub?.cancel();
    _countdownTimer?.cancel();
    _isCrashDetected = false;
    _countdown = _countdownSeconds;
    notifyListeners();
    debugPrint('[CrashDetection] Stopped');
  }

  void _onAccelEvent(AccelerometerEvent event) {
    if (_isCrashDetected) return;
    final double magnitude =
        sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
    if (magnitude > _crashMagnitudeThreshold &&
        (_currentSpeedKmh ?? 0) > _minSpeedKmh) {
      _triggerCrashAlert();
    }
  }

  void _triggerCrashAlert() {
    if (_isCrashDetected) return;
    _isCrashDetected = true;
    _countdown = _countdownSeconds;
    notifyListeners();

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _countdown--;
      notifyListeners();
      if (_countdown <= 0) {
        timer.cancel();
        _triggerSOS();
      }
    });
  }

  void cancelCrashAlert() {
    _countdownTimer?.cancel();
    _isCrashDetected = false;
    _countdown = _countdownSeconds;
    notifyListeners();
    debugPrint('[CrashDetection] Alert cancelled by user');
  }

  void triggerManualSOS() {
    _isCrashDetected = true;
    _countdown = 0;
    notifyListeners();
    _triggerSOS();
  }

  Future<void> _triggerSOS() async {
    _isCrashDetected = false;
    notifyListeners();

    final lat = _currentLat ?? 0.0;
    final lng = _currentLng ?? 0.0;
    final name = _userName ?? 'Rider';

    // 1. Update user status in Firebase RTDB
    if (_groupId != null && _userId != null) {
      try {
        await _dbService.updateEmergencyStatus(_groupId!, _userId!, 'emergency');
      } catch (e) {
        debugPrint('[CrashDetection] Firebase status update failed: $e');
      }

      // 2. Send SOS chat message
      try {
        final msg = ChatMessage(
          id: const Uuid().v4(),
          senderId: 'sos_system',
          senderName: '🚨 SOS ALERT',
          text:
              '🆘 EMERGENCY! $name may have crashed at https://maps.google.com/?q=$lat,$lng — Location: ($lat, $lng)',
          timestamp: DateTime.now().millisecondsSinceEpoch,
        );
        unawaited(_dbService.sendMessage(_groupId!, msg));
      } catch (e) {
        debugPrint('[CrashDetection] Chat message failed: $e');
      }
    }

    // 3. Launch SMS to emergency contact
    if (_emergencyPhone != null && _emergencyPhone!.isNotEmpty) {
      final body = Uri.encodeComponent(
        'EMERGENCY: $name may have crashed. Location: https://maps.google.com/?q=$lat,$lng',
      );
      final smsUri = Uri.parse('sms:$_emergencyPhone?body=$body');
      try {
        if (await canLaunchUrl(smsUri)) {
          await launchUrl(smsUri);
        }
      } catch (e) {
        debugPrint('[CrashDetection] SMS launch failed: $e');
      }
    }
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }
}
