class UserModel {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final int timestamp;
  final String status; // e.g., 'active', 'stopped', 'emergency'
  final bool isDetoured;

  UserModel({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    required this.status,
    this.isDetoured = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp,
      'status': status,
      'isDetoured': isDetoured,
    };
  }

  factory UserModel.fromMap(Map<dynamic, dynamic> map, String documentId) {
    return UserModel(
      id: map['id'] ?? documentId,
      name: map['name'] ?? '',
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      timestamp: map['timestamp'] ?? 0,
      status: map['status'] ?? 'active',
      isDetoured: map['isDetoured'] ?? false,
    );
  }
}
