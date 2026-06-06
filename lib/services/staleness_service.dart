import 'package:flutter/material.dart';

class StalenessService {
  static String getSignalStatus(int userTimestamp) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final diff = now - userTimestamp;
    if (diff < 5000) return 'fresh';
    if (diff < 30000) return 'stale';
    return 'offline';
  }

  static Color getSignalColor(String status) {
    switch (status) {
      case 'fresh':
        return Colors.greenAccent;
      case 'stale':
        return Colors.yellowAccent;
      default:
        return Colors.redAccent;
    }
  }

  static String getSignalLabel(String status) {
    switch (status) {
      case 'fresh':
        return 'Live';
      case 'stale':
        return 'Stale';
      default:
        return 'Offline';
    }
  }

  static double getMarkerOpacity(int userTimestamp) {
    final status = getSignalStatus(userTimestamp);
    switch (status) {
      case 'fresh':
        return 1.0;
      case 'stale':
        return 0.5;
      default:
        return 0.25;
    }
  }

  static String secondsSinceLabel(int userTimestamp) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final seconds = ((now - userTimestamp) / 1000).round();
    if (seconds < 60) return 'Last updated ${seconds}s ago';
    final minutes = (seconds / 60).round();
    return 'Last updated ${minutes}m ago';
  }
}
