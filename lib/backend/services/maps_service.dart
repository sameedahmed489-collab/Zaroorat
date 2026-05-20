import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'dart:math';
import '../config/api_keys.dart';

class MapsService {
  /// API 2 - Finds real businesses nearby using Google Places API.
  static Future<List<Map<String, dynamic>>> findRealProviders(
    double lat,
    double lng,
    String service,
  ) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
      '?location=$lat,$lng'
      '&radius=5000'
      '&keyword=${Uri.encodeComponent(service)}'
      '&key=${ApiKeys.googleCloud}',
    );

    try {
      final response = await http.get(url);
      final data = jsonDecode(response.body);

      if (data['status'] == 'OK') {
        return (data['results'] as List).map((place) => {
          'id': place['place_id'],
          'name': place['name'],
          'rating': (place['rating'] ?? 4.0).toDouble(),
          'lat': place['geometry']['location']['lat'],
          'lng': place['geometry']['location']['lng'],
          'location': place['vicinity'] ?? 'Nearby',
          'service': service,
          'price': 1000 + (Random().nextInt(2000)), // Mock price for real places
          'available': true,
          'isRealPlace': true,
          'photoUrl': (place['photos'] != null && (place['photos'] as List).isNotEmpty)
              ? 'https://maps.googleapis.com/maps/api/place/photo?maxwidth=400&photo_reference=${place['photos'][0]['photo_reference']}&key=${ApiKeys.googleCloud}'
              : null,
        }).toList();
      }
    } catch (e) {
      // SILENT
    }
    return [];
  }

  /// API 3 - Gets real travel distance and duration using Distance Matrix API.
  static Future<Map<String, dynamic>> getRealDistance(
    double originLat,
    double originLng,
    double destLat,
    double destLng,
  ) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/distancematrix/json'
      '?origins=$originLat,$originLng'
      '&destinations=$destLat,$destLng'
      '&mode=driving'
      '&key=${ApiKeys.googleCloud}',
    );

    try {
      final response = await http.get(url);
      final data = jsonDecode(response.body);

      if (data['status'] == 'OK') {
        final element = data['rows'][0]['elements'][0];
        if (element['status'] == 'OK') {
          return {
            'distance': element['distance']['text'],
            'duration': element['duration']['text'],
            'distanceValue': element['distance']['value'], // in meters
            'durationValue': element['duration']['value'], // in seconds
          };
        }
      }
    } catch (e) {
      // SILENT
    }
    
    // Fallback if API fails
    return {
      'distance': 'Unknown',
      'duration': 'Calculating...',
      'distanceValue': 0,
      'durationValue': 0,
    };
  }

  /// API 5 - Gets real road route between two points using Directions API.
  static Future<List<LatLng>> getRealRoute(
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
        final points = data['routes'][0]['overview_polyline']['points'];
        return decodePolyline(points);
      }
    } catch (e) {
      // SILENT
    }
    return [];
  }

  /// Helper to decode Google polyline string to LatLng points.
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

// Add missing import

