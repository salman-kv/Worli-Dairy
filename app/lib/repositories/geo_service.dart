import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../core/geo.dart';

/// Looks places up and plans road routes with free OpenStreetMap services
/// (Nominatim for addresses, OSRM for roads). No account or key is needed.
/// Every call returns null or an empty list instead of throwing, because a
/// map that cannot load must never stop an order or a delivery.
class GeoService {
  final http.Client _client;
  final Map<String, RoadRoute?> _routes = {}; // by stops key, so a repeat costs nothing

  GeoService({http.Client? client}) : _client = client ?? http.Client();

  // Nominatim asks apps to say who they are. Browsers do not allow the header.
  static final Map<String, String> _headers = {
    if (!kIsWeb) 'User-Agent': 'WorliDairy/1.0 (take-home demo app)',
    'Accept-Language': 'en',
  };

  Future<String?> _get(Uri uri, {int seconds = 10}) async {
    try {
      final r = await _client.get(uri, headers: _headers).timeout(Duration(seconds: seconds));
      return r.statusCode == 200 ? r.body : null;
    } catch (_) {
      return null;
    }
  }

  /// Addresses matching [query], near Mumbai first.
  Future<List<Place>> search(String query) async {
    final q = query.trim();
    if (q.length < 3) return const [];
    final body = await _get(Uri.https('nominatim.openstreetmap.org', '/search', {
      'format': 'jsonv2',
      'addressdetails': '1',
      'limit': '5',
      'countrycodes': 'in',
      'viewbox': '72.75,19.30,73.05,18.85', // Mumbai
      'q': q,
    }));
    return body == null ? const [] : GeoRules.placesFromSearch(body);
  }

  /// The address at a point on the map, or null when it cannot be found.
  Future<String?> addressAt(LatLng p) async {
    final body = await _get(Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'addressdetails': '1',
      'zoom': '18',
      'lat': p.latitude.toString(),
      'lon': p.longitude.toString(),
    }));
    return body == null ? null : GeoRules.addressFromReverse(body);
  }

  /// A driving route through [stops] in order, or null if the road service is
  /// not reachable (the map then draws straight lines instead).
  Future<RoadRoute?> roadRoute(List<LatLng> stops) async {
    if (stops.length < 2) return null;
    final key = GeoRules.routeKey(stops);
    if (_routes.containsKey(key) && _routes[key] != null) return _routes[key];
    final body = await _get(GeoRules.osrmRoute(stops), seconds: 15);
    final route = body == null ? null : RoadRoute.parse(body);
    if (route != null) _routes[key] = route; // a failure is not remembered, so it can retry
    return route;
  }
}
