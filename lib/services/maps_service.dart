import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import '../constants/api_keys.dart';
import '../constants/theme.dart';

class PlaceSuggestion {
  final String placeId;
  final String mainText;
  final String secondaryText;
  final String description;

  PlaceSuggestion({
    required this.placeId,
    required this.mainText,
    required this.secondaryText,
    required this.description,
  });
}

class PickedLocation {
  final String address;
  final double latitude;
  final double longitude;
  final double? radiusKm;
  final bool isNationwide;

  const PickedLocation({
    required this.address,
    required this.latitude,
    required this.longitude,
    this.radiusKm,
    this.isNationwide = false,
  });
}

class MapsService {
  static const String _key = ApiKeys.googleMapsApiKey;

  /// Great-circle distance in kilometers using the Haversine formula.
  static double distanceKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const double earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  /// Search places as the user types using Google Places Autocomplete API.
  static Future<List<PlaceSuggestion>> autocompletePlaces(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    final uri = Uri.https(
      'maps.googleapis.com',
      '/maps/api/place/autocomplete/json',
      {
        'input': trimmed,
        'key': _key,
      },
    );

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return [];
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final predictions = data['predictions'] as List<dynamic>? ?? [];
      return predictions.map((item) {
        final map = item as Map<String, dynamic>;
        final structured =
            map['structured_formatting'] as Map<String, dynamic>? ?? {};
        return PlaceSuggestion(
          placeId: map['place_id'] ?? '',
          mainText: structured['main_text'] ?? map['description'] ?? '',
          secondaryText: structured['secondary_text'] ?? '',
          description: map['description'] ?? '',
        );
      }).toList();
    } catch (e) {
      debugPrint('Places autocomplete error: $e');
      return [];
    }
  }

  /// Resolve a place_id into exact coordinates and formatted address.
  static Future<PickedLocation?> getPlaceDetails(String placeId) async {
    if (placeId.isEmpty) return null;

    final uri = Uri.https(
      'maps.googleapis.com',
      '/maps/api/place/details/json',
      {
        'place_id': placeId,
        'fields': 'geometry,formatted_address,name',
        'key': _key,
      },
    );

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final result = data['result'] as Map<String, dynamic>?;
      if (result == null) return null;

      final location =
          (result['geometry']?['location']) as Map<String, dynamic>?;
      if (location == null) return null;

      final lat = (location['lat'] as num).toDouble();
      final lng = (location['lng'] as num).toDouble();
      final formatted =
          (result['formatted_address'] ?? result['name'] ?? '') as String;

      return PickedLocation(
        address: formatted,
        latitude: lat,
        longitude: lng,
      );
    } catch (e) {
      debugPrint('Place details error: $e');
      return null;
    }
  }

  /// Geocode a typed address directly into coordinates (also used as fallback).
  static Future<PickedLocation?> geocodeAddress(String address) async {
    final trimmed = address.trim();
    if (trimmed.isEmpty) return null;

    final uri = Uri.https(
      'maps.googleapis.com',
      '/maps/api/geocode/json',
      {
        'address': trimmed,
        'key': _key,
      },
    );

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final results = data['results'] as List<dynamic>? ?? [];
      if (results.isEmpty) return null;

      final first = results.first as Map<String, dynamic>;
      final loc = first['geometry']?['location'] as Map<String, dynamic>?;
      if (loc == null) return null;

      return PickedLocation(
        address: (first['formatted_address'] ?? trimmed) as String,
        latitude: (loc['lat'] as num).toDouble(),
        longitude: (loc['lng'] as num).toDouble(),
      );
    } catch (e) {
      debugPrint('Forward geocode error: $e');
      return null;
    }
  }

  /// Reverse-geocode coordinates from the custom marker into an address string.
  static Future<String> reverseGeocode(double lat, double lng) async {
    final uri = Uri.https(
      'maps.googleapis.com',
      '/maps/api/geocode/json',
      {
        'latlng': '$lat,$lng',
        'key': _key,
      },
    );

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final results = data['results'] as List<dynamic>? ?? [];
        if (results.isNotEmpty) {
          final first = results.first as Map<String, dynamic>;
          final formatted = first['formatted_address'] as String?;
          if (formatted != null && formatted.isNotEmpty) {
            return formatted;
          }
        }
      }
    } catch (e) {
      debugPrint('Reverse geocode error: $e');
    }

    return '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
  }

  /// Builds a custom Dohive-branded map marker icon (teal teardrop with white ring and coral center).
  static Future<BitmapDescriptor> createCustomDohiveMarker() async {
    const double size = 112;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final center = const Offset(size / 2, size * 0.38);

    // Drop shadow
    canvas.drawCircle(
      Offset(size / 2, size * 0.88),
      14,
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );

    // Outer teardrop path
    final pinPath = Path()
      ..moveTo(size / 2, size * 0.88)
      ..quadraticBezierTo(size * 0.14, size * 0.56, size * 0.18, size * 0.36)
      ..arcToPoint(
        Offset(size * 0.82, size * 0.36),
        radius: const Radius.circular(36),
        clockwise: true,
      )
      ..quadraticBezierTo(size * 0.86, size * 0.56, size / 2, size * 0.88)
      ..close();

    canvas.drawPath(
      pinPath,
      Paint()..color = DohiveTheme.primaryTeal,
    );

    // White border ring
    canvas.drawPath(
      pinPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5,
    );

    // Inner white disc
    canvas.drawCircle(
      center,
      19,
      Paint()..color = Colors.white,
    );

    // Coral center dot
    canvas.drawCircle(
      center,
      10,
      Paint()..color = DohiveTheme.coral,
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      return BitmapDescriptor.defaultMarkerWithHue(174.0);
    }
    return BitmapDescriptor.bytes(
      Uint8List.view(byteData.buffer),
      imagePixelRatio: 2.2,
    );
  }
}
