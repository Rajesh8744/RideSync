import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/waypoint_model.dart';

class RouteService {
  /// Fetches a route between a start and end point, with optional waypoints.
  static Future<List<LatLng>?> fetchRoute({
    required LatLng start,
    required LatLng end,
    List<Waypoint> waypoints = const [],
  }) async {
    String coords = '${start.longitude},${start.latitude};';
    for (var wp in waypoints) {
      coords += '${wp.lng},${wp.lat};';
    }
    coords += '${end.longitude},${end.latitude}';

    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/$coords?overview=full&geometries=polyline',
    );

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['code'] == 'Ok' &&
            data['routes'] != null &&
            (data['routes'] as List).isNotEmpty) {
          return decodePolyline(data['routes'][0]['geometry']);
        }
      }
    } catch (_) {}
    return null;
  }

  /// Decodes an encoded polyline string into a list of LatLng points.
  static List<LatLng> decodePolyline(String encoded) {
    List<LatLng> poly = [];
    int index = 0, len = encoded.length, lat = 0, lng = 0;
    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      lat += ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      lng += ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      poly.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return poly;
  }
}
