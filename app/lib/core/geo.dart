import 'dart:convert';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

/// A delivery location: the address text the customer confirmed and the exact
/// point on the map. The rider navigates to the point, and reads the text.
class Place extends Equatable {
  final String address;
  final double lat;
  final double lng;
  const Place({required this.address, required this.lat, required this.lng});

  LatLng get point => LatLng(lat, lng);

  Place withAddress(String text) => Place(address: text, lat: lat, lng: lng);

  @override
  List<Object?> get props => [address, lat, lng];
}

/// A driving route along roads: the line to draw and the totals.
class RoadRoute extends Equatable {
  final List<LatLng> points;
  final double km;
  final double minutes;
  const RoadRoute({required this.points, required this.km, required this.minutes});

  /// Reads an OSRM `route` answer (GeoJSON geometry). Null if there is no route.
  static RoadRoute? parse(String body) {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      if (json['code'] != 'Ok') return null;
      final route = (json['routes'] as List).first as Map<String, dynamic>;
      final coords = (route['geometry']['coordinates'] as List)
          .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
          .toList();
      if (coords.length < 2) return null;
      return RoadRoute(
        points: coords,
        km: (route['distance'] as num).toDouble() / 1000,
        minutes: (route['duration'] as num).toDouble() / 60,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  List<Object?> get props => [points, km, minutes];
}

/// Where the dairy delivers, distances and the links that open Google Maps.
class GeoRules {
  /// The Worli hub. The map opens here, and the delivery area is measured from it.
  static const hub = LatLng(19.0100, 72.8200);

  /// Customers further than this from the hub cannot be served by the morning round.
  static const radiusKm = 25.0;

  /// Straight-line distance in kilometres.
  static double distanceKm(LatLng a, LatLng b) => const Distance().as(LengthUnit.Meter, a, b) / 1000;

  static bool inServiceArea(LatLng p) => distanceKm(hub, p) <= radiusKm;

  /// Reads a Nominatim reverse-geocoding answer into one short line, or null.
  static String? addressFromReverse(String body) {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      if (json['error'] != null) return null;
      return _shorten(json);
    } catch (_) {
      return null;
    }
  }

  /// Reads a Nominatim search answer into places (at most 5).
  static List<Place> placesFromSearch(String body) {
    try {
      final list = jsonDecode(body) as List;
      return [
        for (final item in list.take(5))
          Place(
            address: _shorten(item as Map<String, dynamic>),
            lat: double.parse(item['lat'].toString()),
            lng: double.parse(item['lon'].toString()),
          ),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// "Shiv Sagar Estate, Dr Annie Besant Road, Worli, Mumbai 400018". Nominatim's
  /// own display name is very long (county, state, country), so keep the useful part.
  static String _shorten(Map<String, dynamic> json) {
    final a = json['address'];
    if (a is Map) {
      String? first(List<String> keys) {
        for (final k in keys) {
          final v = a[k];
          if (v is String && v.trim().isNotEmpty) return v.trim();
        }
        return null;
      }

      final parts = <String>[
        ?first(['building', 'amenity', 'shop', 'tourism', 'leisure', 'office']),
        ?first(['house_number']),
        ?first(['road', 'pedestrian', 'footway']),
        ?first(['neighbourhood', 'suburb', 'quarter', 'residential']),
        ?first(['city_district', 'city', 'town', 'village', 'state_district']),
        ?first(['postcode']),
      ];
      // house_number joins the road: "12 Dr Annie Besant Road".
      if (parts.length >= 2 && a['house_number'] is String && a['road'] is String) {
        final i = parts.indexOf((a['house_number'] as String).trim());
        if (i >= 0 && i + 1 < parts.length) {
          parts[i] = '${parts[i]} ${parts[i + 1]}';
          parts.removeAt(i + 1);
        }
      }
      if (parts.isNotEmpty) return parts.join(', ');
    }
    final name = (json['display_name'] ?? '').toString();
    return name.split(',').take(4).map((s) => s.trim()).join(', ');
  }

  // ---- Google Maps links ----

  /// Turn-by-turn directions to one point, from wherever the rider is.
  static Uri directionsTo(LatLng to) => Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': '${to.latitude},${to.longitude}',
        'travelmode': 'driving',
      });

  /// Falls back to a text search when a customer has no saved point.
  static Uri searchAddress(String address) =>
      Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': address});

  /// The whole round in one go: the last stop is the destination and the ones
  /// before it are waypoints (Google Maps allows 9). Null for no stops.
  static Uri? wholeRound(List<LatLng> stops) {
    if (stops.isEmpty) return null;
    final used = stops.take(10).toList();
    String at(LatLng p) => '${p.latitude},${p.longitude}';
    return Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': at(used.last),
      if (used.length > 1) 'waypoints': used.take(used.length - 1).map(at).join('|'),
      'travelmode': 'driving',
    });
  }

  /// OSRM request for a road route through [stops] in order.
  static Uri osrmRoute(List<LatLng> stops) {
    final path = stops.map((p) => '${p.longitude.toStringAsFixed(6)},${p.latitude.toStringAsFixed(6)}').join(';');
    return Uri.parse('https://router.project-osrm.org/route/v1/driving/$path?overview=full&geometries=geojson');
  }

  /// A key that changes when the stops or their order change (to cache a route).
  static String routeKey(List<LatLng> stops) =>
      stops.map((p) => '${p.latitude.toStringAsFixed(5)},${p.longitude.toStringAsFixed(5)}').join('|');

  /// The smallest box that holds all points, for fitting the map to the route.
  static ({LatLng sw, LatLng ne})? bounds(List<LatLng> points) {
    if (points.isEmpty) return null;
    final lats = points.map((p) => p.latitude);
    final lngs = points.map((p) => p.longitude);
    return (
      sw: LatLng(lats.reduce(math.min), lngs.reduce(math.min)),
      ne: LatLng(lats.reduce(math.max), lngs.reduce(math.max)),
    );
  }
}
