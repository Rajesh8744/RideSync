import 'user_model.dart';
import 'waypoint_model.dart';

class GroupModel {
  final String id;
  final String name;
  final Map<String, UserModel> members;
  final List<Waypoint> waypoints;
  final String? destinationName;
  final double? destinationLat;
  final double? destinationLng;

  GroupModel({
    required this.id,
    required this.name,
    required this.members,
    required this.waypoints,
    this.destinationName,
    this.destinationLat,
    this.destinationLng,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'members': members.map((k, v) => MapEntry(k, v.toMap())),
      'waypoints': waypoints.map((w) => w.toMap()).toList(),
      'destinationName': destinationName,
      'destinationLat': destinationLat,
      'destinationLng': destinationLng,
    };
  }

  factory GroupModel.fromMap(Map<dynamic, dynamic> map, String documentId) {
    Map<String, UserModel> parsedMembers = {};
    if (map['members'] != null) {
      Map<dynamic, dynamic> membersMap = map['members'];
      membersMap.forEach((key, value) {
        parsedMembers[key.toString()] = UserModel.fromMap(value, key.toString());
      });
    }
    
    List<Waypoint> parsedWaypoints = [];
    if (map['waypoints'] != null) {
      if (map['waypoints'] is List) {
        parsedWaypoints = (map['waypoints'] as List).map((w) => Waypoint.fromMap(w, w['id'])).toList();
      } else if (map['waypoints'] is Map) {
        Map<dynamic, dynamic> waypointMap = map['waypoints'];
        waypointMap.forEach((key, value) {
          parsedWaypoints.add(Waypoint.fromMap(value, key.toString()));
        });
      }
    }

    return GroupModel(
      id: map['id'] ?? documentId,
      name: map['name'] ?? '',
      members: parsedMembers,
      waypoints: parsedWaypoints,
      destinationName: map['destinationName']?.toString(),
      destinationLat: map['destinationLat'] != null ? double.tryParse(map['destinationLat'].toString()) : null,
      destinationLng: map['destinationLng'] != null ? double.tryParse(map['destinationLng'].toString()) : null,
    );
  }
}

