import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';

class PlacesService {
  static Future<List<Map<String, dynamic>>> fetchNearbyFuelStations(LatLng location) async {
    final query = '''
      [out:json][timeout:25];
      node["amenity"="fuel"](around:5000, ${location.latitude}, ${location.longitude});
      out body;
    ''';
    return _executeOverpassQuery(query);
  }

  static Future<List<Map<String, dynamic>>> fetchFuelStationsAlongRoute(List<LatLng> route) async {
    if (route.isEmpty) return [];

    // Sample up to 10 points along the route to keep query size manageable
    List<LatLng> sampledPoints = [];
    int step = (route.length / 10).ceil();
    if (step == 0) step = 1;
    
    for (int i = 0; i < route.length; i += step) {
      sampledPoints.add(route[i]);
    }
    // Always include the destination
    if (sampledPoints.last != route.last) {
      sampledPoints.add(route.last);
    }

    String aroundQueries = '';
    for (var point in sampledPoints) {
      aroundQueries += 'node["amenity"="fuel"](around:3000, ${point.latitude}, ${point.longitude});\n';
    }

    final query = '''
      [out:json][timeout:25];
      (
$aroundQueries
      );
      out body;
    ''';

    return _executeOverpassQuery(query);
  }

  static Future<List<Map<String, dynamic>>> _executeOverpassQuery(String query) async {
    final url = Uri.parse('https://overpass-api.de/api/interpreter');
    try {
      final response = await http.post(url, body: query);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List<Map<String, dynamic>> stations = [];
        
        // Use a set to avoid duplicates if multiple around queries match the same station
        Set<String> seenIds = {};

        for (var element in data['elements']) {
          if (element['type'] == 'node') {
            String id = element['id'].toString();
            if (seenIds.contains(id)) continue;
            seenIds.add(id);

            stations.add({
              'id': id,
              'name': element['tags']?['name'] ?? element['tags']?['brand'] ?? 'Fuel Station',
              'lat': element['lat'],
              'lng': element['lon'],
              'address': element['tags']?['operator'] ?? 'Nearby Station',
            });
          }
        }
        return stations;
      }
    } catch (e) {
      print('Error fetching fuel stations from Overpass: $e');
    }
    return [];
  }
}
