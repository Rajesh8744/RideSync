import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/group_model.dart';
import '../models/waypoint_model.dart';
import '../models/chat_model.dart';
import 'package:uuid/uuid.dart';

class DatabaseService {
  final FirebaseDatabase _db = FirebaseDatabase.instance;

  // Create a new group and return the group ID
  Future<String> createGroup(
    String groupName,
    UserModel creator, {
    String? destName,
    double? destLat,
    double? destLng,
  }) async {
    final groupId = const Uuid()
        .v4()
        .substring(0, 6)
        .toUpperCase(); // Short code

    await _db.ref('groups/$groupId').set({
      'id': groupId,
      'name': groupName,
      'createdAt': ServerValue.timestamp,
      'destinationName': ?destName,
      'destinationLat': ?destLat,
      'destinationLng': ?destLng,
    });

    await joinGroup(groupId, creator);
    return groupId;
  }

  // Check if a group exists
  Future<bool> groupExists(String groupId) async {
    final snapshot = await _db.ref('groups/$groupId').get();
    return snapshot.exists;
  }

  // Get a group's name from its ID securely before joining
  Future<String?> getGroupName(String groupId) async {
    final snapshot = await _db.ref('groups/$groupId/name').get();
    if (snapshot.exists) {
      return snapshot.value.toString();
    }
    return null;
  }

  // Join a group
  Future<void> joinGroup(String groupId, UserModel user) async {
    await _db.ref('groups/$groupId/members/${user.id}').set(user.toMap());
  }

  // Update user location and status within a group
  Future<void> updateUserState(String groupId, UserModel user) async {
    await _db.ref('groups/$groupId/members/${user.id}').update(user.toMap());
  }

  // Stream members of a group
  Stream<GroupModel?> streamGroup(String groupId) {
    return _db.ref('groups/$groupId').onValue.map((event) {
      if (event.snapshot.exists) {
        final data = event.snapshot.value as Map<dynamic, dynamic>;
        return GroupModel.fromMap(data, event.snapshot.key!);
      }
      return null;
    });
  }

  // Leave group
  Future<void> leaveGroup(String groupId, String userId) async {
    await _db.ref('groups/$groupId/members/$userId').remove();
  }

  // Update only the status field for emergency / SOS
  Future<void> updateEmergencyStatus(
    String groupId,
    String userId,
    String status,
  ) async {
    await _db.ref('groups/$groupId/members/$userId').update({'status': status});
  }

  // Get emergency phone number stored in user profile
  Future<String?> getEmergencyPhone(String userId) async {
    try {
      final snap = await _db
          .ref('users/$userId/profile/emergencyContactPhone')
          .get();
      if (snap.exists) return snap.value?.toString();
    } catch (e) {
      debugPrint('[DB] getEmergencyPhone error: $e');
    }
    return null;
  }

  // --- CHAT SYSTEM ---
  Future<void> sendMessage(String groupId, ChatMessage message) async {
    await _db
        .ref('groups/$groupId/messages/${message.id}')
        .set(message.toMap());
  }

  Stream<List<ChatMessage>> streamMessages(String groupId) {
    return _db.ref('groups/$groupId/messages').onValue.map((event) {
      if (event.snapshot.exists) {
        final data = event.snapshot.value as Map<dynamic, dynamic>;
        List<ChatMessage> messages = [];
        data.forEach((key, value) {
          messages.add(
            ChatMessage.fromMap(value as Map<dynamic, dynamic>, key.toString()),
          );
        });
        messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        return messages;
      }
      return [];
    });
  }

  // --- WAYPOINTS SYSTEM ---
  Future<void> addWaypoint(String groupId, Waypoint waypoint) async {
    await _db
        .ref('groups/$groupId/waypoints/${waypoint.id}')
        .set(waypoint.toMap());
  }

  Future<void> removeWaypoint(String groupId, String waypointId) async {
    await _db.ref('groups/$groupId/waypoints/$waypointId').remove();
  }

  Future<void> markWaypointArrived(
    String groupId,
    String waypointId,
    String userId,
  ) async {
    await _db
        .ref('groups/$groupId/waypoints/$waypointId/arrivals/$userId')
        .set(true);
  }

  // --- REACTIONS SYSTEM ---
  Future<void> addReaction(
    String groupId,
    String messageId,
    String userId,
    String emoji,
  ) async {
    await _db
        .ref('groups/$groupId/messages/$messageId/reactions/$userId')
        .set(emoji);
  }

  Future<void> removeReaction(
    String groupId,
    String messageId,
    String userId,
  ) async {
    await _db
        .ref('groups/$groupId/messages/$messageId/reactions/$userId')
        .remove();
  }

  // --- RIDE HISTORY ---
  Future<void> saveRideHistory({
    required String userId,
    required String groupId,
    required String groupName,
    required int startTime,
    required int endTime,
    required double distanceKm,
    required int memberCount,
  }) async {
    final rideId = const Uuid().v4();
    final duration = endTime - startTime;
    await _db.ref('users/$userId/rideHistory/$rideId').set({
      'rideId': rideId,
      'groupId': groupId,
      'groupName': groupName,
      'startTime': startTime,
      'endTime': endTime,
      'durationMs': duration,
      'distanceKm': distanceKm,
      'memberCount': memberCount,
    });
    // Update leaderboard stats
    await updateLeaderboardStats(userId: userId, distanceKm: distanceKm);
  }

  Future<List<Map<String, dynamic>>> getRideHistory(String userId) async {
    try {
      final snap = await _db.ref('users/$userId/rideHistory').get();
      if (!snap.exists || snap.value == null) return [];
      final data = Map<dynamic, dynamic>.from(snap.value as Map);
      final list = data.values
          .map((v) => Map<String, dynamic>.from(v as Map))
          .toList();
      list.sort((a, b) =>
          (b['startTime'] as int).compareTo(a['startTime'] as int));
      return list;
    } catch (e) {
      debugPrint('[DB] getRideHistory error: $e');
      return [];
    }
  }

  // --- LEADERBOARD ---
  Future<void> updateLeaderboardStats({
    required String userId,
    required double distanceKm,
  }) async {
    final ref = _db.ref('leaderboard/$userId');
    final snap = await ref.get();
    double current = 0;
    int rides = 0;
    String name = 'Rider';
    if (snap.exists && snap.value != null) {
      final data = Map<dynamic, dynamic>.from(snap.value as Map);
      current = (data['totalDistanceKm'] ?? 0).toDouble();
      rides = (data['totalRides'] ?? 0) as int;
      name = data['name'] ?? 'Rider';
    }
    await ref.set({
      'userId': userId,
      'name': name,
      'totalDistanceKm': current + distanceKm,
      'totalRides': rides + 1,
    });
  }

  Future<void> setLeaderboardName(String userId, String name) async {
    await _db.ref('leaderboard/$userId/name').set(name);
    await _db.ref('leaderboard/$userId/userId').set(userId);
  }

  Future<List<Map<String, dynamic>>> getLeaderboard() async {
    try {
      final snap = await _db
          .ref('leaderboard')
          .orderByChild('totalDistanceKm')
          .limitToLast(50)
          .get();
      if (!snap.exists || snap.value == null) return [];
      final data = Map<dynamic, dynamic>.from(snap.value as Map);
      final list = data.values
          .map((v) => Map<String, dynamic>.from(v as Map))
          .toList();
      list.sort((a, b) =>
          (b['totalDistanceKm'] as num).compareTo(a['totalDistanceKm'] as num));
      return list;
    } catch (e) {
      debugPrint('[DB] getLeaderboard error: $e');
      return [];
    }
  }

  // --- ROUTE DISCOVERY ---
  Future<void> saveRoute({
    required String groupId,
    required String groupName,
    required String? destinationName,
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
    required double distanceKm,
    required int riderCount,
  }) async {
    final routeId = const Uuid().v4();
    await _db.ref('routes/$routeId').set({
      'routeId': routeId,
      'groupId': groupId,
      'groupName': groupName,
      'destinationName': destinationName ?? 'Unknown',
      'startLat': startLat,
      'startLng': startLng,
      'endLat': endLat,
      'endLng': endLng,
      'distanceKm': distanceKm,
      'riderCount': riderCount,
      'timestamp': ServerValue.timestamp,
    });
  }

  Future<List<Map<String, dynamic>>> getRoutes() async {
    try {
      final snap = await _db
          .ref('routes')
          .orderByChild('timestamp')
          .limitToLast(30)
          .get();
      if (!snap.exists || snap.value == null) return [];
      final data = Map<dynamic, dynamic>.from(snap.value as Map);
      final list = data.values
          .map((v) => Map<String, dynamic>.from(v as Map))
          .toList();
      list.sort((a, b) =>
          (b['timestamp'] ?? 0).toString().compareTo((a['timestamp'] ?? 0).toString()));
      return list;
    } catch (e) {
      debugPrint('[DB] getRoutes error: $e');
      return [];
    }
  }

  // --- CHALLENGES ---
  static const List<Map<String, dynamic>> allChallenges = [
    {'id': 'ride_1', 'title': 'First Ride', 'desc': 'Complete your first convoy ride', 'goal': 1, 'type': 'rides', 'emoji': '🏁'},
    {'id': 'ride_5', 'title': 'Regular Rider', 'desc': 'Complete 5 convoy rides', 'goal': 5, 'type': 'rides', 'emoji': '🏍️'},
    {'id': 'ride_10', 'title': 'Road Warrior', 'desc': 'Complete 10 convoy rides', 'goal': 10, 'type': 'rides', 'emoji': '⚔️'},
    {'id': 'ride_25', 'title': 'Convoy Master', 'desc': 'Complete 25 convoy rides', 'goal': 25, 'type': 'rides', 'emoji': '👑'},
    {'id': 'dist_10', 'title': 'First 10 KM', 'desc': 'Ride 10 km total in convoys', 'goal': 10, 'type': 'distance', 'emoji': '📍'},
    {'id': 'dist_50', 'title': 'Fifty Strong', 'desc': 'Ride 50 km total in convoys', 'goal': 50, 'type': 'distance', 'emoji': '🔥'},
    {'id': 'dist_100', 'title': 'Century Rider', 'desc': 'Ride 100 km total in convoys', 'goal': 100, 'type': 'distance', 'emoji': '💯'},
    {'id': 'dist_500', 'title': 'Iron Rider', 'desc': 'Ride 500 km total in convoys', 'goal': 500, 'type': 'distance', 'emoji': '🦾'},
  ];

  Future<Map<String, dynamic>> getChallengeProgress(String userId) async {
    try {
      final snap = await _db.ref('leaderboard/$userId').get();
      if (snap.exists && snap.value != null) {
        return Map<String, dynamic>.from(snap.value as Map);
      }
    } catch (e) {
      debugPrint('[DB] getChallengeProgress error: $e');
    }
    return {};
  }
}

