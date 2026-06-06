class Waypoint {
  final String id;
  final String name;
  final double lat;
  final double lng;
  final String type; // 'fuel', 'food', 'rest', 'scenic'
  final Map<String, bool> arrivals; // userId -> true

  Waypoint({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.type,
    required this.arrivals,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'lat': lat,
      'lng': lng,
      'type': type,
      'arrivals': arrivals,
    };
  }

  factory Waypoint.fromMap(Map<dynamic, dynamic> map, String documentId) {
    Map<String, bool> parsedArrivals = {};
    if (map['arrivals'] != null) {
      Map<dynamic, dynamic> arrivalsMap = map['arrivals'];
      arrivalsMap.forEach((key, value) {
        parsedArrivals[key.toString()] = value == true;
      });
    }

    return Waypoint(
      id: map['id'] ?? documentId,
      name: map['name'] ?? 'Waypoint',
      lat: (map['lat'] ?? 0.0).toDouble(),
      lng: (map['lng'] ?? 0.0).toDouble(),
      type: map['type'] ?? 'rest',
      arrivals: parsedArrivals,
    );
  }
}
