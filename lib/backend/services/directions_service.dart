import 'dart:developer' as developer;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../config/api_keys.dart';

class DirectionsService {
  /// Get driving directions between two points
  static Future<Map<String, dynamic>> getDirections(
    double originLat,
    double originLng,
    double destLat,
    double destLng,
  ) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/directions/json'
      '?origin=$originLat,$originLng'
      '&destination=$destLat,$destLng'
      '&mode=driving'
      '&key=${ApiKeys.googleCloud}',
    );

    try {
      final response = await http.get(url);
      final data = jsonDecode(response.body);

      if (data['status'] == 'OK' && data['routes'].isNotEmpty) {
        final route = data['routes'][0];
        final leg = route['legs'][0];

        return {
          'distance': leg['distance']['text'],
          'distanceValue': leg['distance']['value'],
          'duration': leg['duration']['text'],
          'durationValue': leg['duration']['value'],
          'steps': leg['steps'].length,
          'startAddress': leg['start_address'],
          'endAddress': leg['end_address'],
        };
      }
    } catch (e) {
      developer.log('Error fetching directions', error: e);
    }

    return {'distance': 'Unknown', 'duration': 'Unknown', 'steps': 0};
  }

  /// Get walking directions between two points
  static Future<Map<String, dynamic>> getWalkingDirections(
    double originLat,
    double originLng,
    double destLat,
    double destLng,
  ) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/directions/json'
      '?origin=$originLat,$originLng'
      '&destination=$destLat,$destLng'
      '&mode=walking'
      '&key=${ApiKeys.googleCloud}',
    );

    try {
      final response = await http.get(url);
      final data = jsonDecode(response.body);

      if (data['status'] == 'OK' && data['routes'].isNotEmpty) {
        final route = data['routes'][0];
        final leg = route['legs'][0];

        return {
          'distance': leg['distance']['text'],
          'distanceValue': leg['distance']['value'],
          'duration': leg['duration']['text'],
          'durationValue': leg['duration']['value'],
        };
      }
    } catch (e) {
      developer.log('Error fetching walking directions', error: e);
    }

    return {'distance': 'Unknown', 'duration': 'Unknown'};
  }

  /// Decode polyline string to LatLng points
  static List<LatLng> decodePolyline(String encoded) {
    List<LatLng> points = [];
    int index = 0;
    int len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }
}
