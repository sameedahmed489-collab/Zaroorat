import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import '../config/api_keys.dart';

class PlacesService {
  /// Search for places using Google Places API
  static Future<List<Map<String, dynamic>>> searchPlaces(
    String query,
    double lat,
    double lng,
  ) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/autocomplete/json'
      '?input=${Uri.encodeComponent(query)}'
      '&location=$lat,$lng'
      '&radius=50000'
      '&key=${ApiKeys.googleCloud}',
    );

    try {
      final response = await http.get(url);
      final data = jsonDecode(response.body);

      if (data['status'] == 'OK') {
        return (data['predictions'] as List)
            .map(
              (place) => {
                'placeId': place['place_id'],
                'mainText': place['main_text'],
                'secondaryText': place['secondary_text'],
                'description': place['description'],
              },
            )
            .toList();
      }
    } catch (e) {
      developer.log('Error searching places', error: e);
    }
    return [];
  }

  /// Get place details by place ID
  static Future<Map<String, dynamic>> getPlaceDetails(String placeId) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/details/json'
      '?place_id=$placeId'
      '&fields=geometry,formatted_address,name'
      '&key=${ApiKeys.googleCloud}',
    );

    try {
      final response = await http.get(url);
      final data = jsonDecode(response.body);

      if (data['status'] == 'OK') {
        final geometry = data['result']['geometry']['location'];
        return {
          'lat': geometry['lat'],
          'lng': geometry['lng'],
          'formattedAddress': data['result']['formatted_address'],
          'name': data['result']['name'],
        };
      }
    } catch (e) {
      developer.log('Error fetching place details', error: e);
    }
    return {};
  }
}
