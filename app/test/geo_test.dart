import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:worli_dairy/core/geo.dart';
import 'package:worli_dairy/features/consumer/cubit/subscription_wizard_cubit.dart';
import 'package:worli_dairy/features/consumer/cubit/wizard_options.dart';
import 'package:worli_dairy/models/delivery.dart';
import 'package:worli_dairy/models/product.dart';
import 'package:worli_dairy/models/profile.dart';
import 'package:worli_dairy/models/subscription.dart';
import 'package:worli_dairy/core/stop_builder.dart';
import 'package:worli_dairy/repositories/geo_service.dart';

const worli = LatLng(19.0176, 72.8172);
const pune = LatLng(18.5204, 73.8567);

const reverseJson = '{"display_name":"Lotus Court, 12, Dr Annie Besant Road, Worli, Mumbai, Maharashtra, 400018, India",'
    '"address":{"building":"Lotus Court","house_number":"12","road":"Dr Annie Besant Road","suburb":"Worli",'
    '"city":"Mumbai","state":"Maharashtra","postcode":"400018","country":"India"}}';

const osrmOk = '{"code":"Ok","routes":[{"distance":12400.5,"duration":1980.0,'
    '"geometry":{"type":"LineString","coordinates":[[72.82,19.01],[72.83,19.02],[72.84,19.03]]}}]}';

void main() {
  group('delivery area', () {
    test('Worli is inside, Pune is outside', () {
      expect(GeoRules.inServiceArea(worli), isTrue);
      expect(GeoRules.inServiceArea(pune), isFalse);
    });

    test('distance is measured from the hub in kilometres', () {
      expect(GeoRules.inServiceArea(GeoRules.hub), isTrue);
      expect(GeoRules.distanceKm(GeoRules.hub, GeoRules.hub), 0);
      // One degree of latitude is about 111 km: 0.3 degrees is outside, 0.1 inside.
      expect(GeoRules.inServiceArea(const LatLng(19.31, 72.82)), isFalse);
      expect(GeoRules.inServiceArea(const LatLng(19.11, 72.82)), isTrue);
    });
  });

  group('addresses from Nominatim', () {
    test('reverse answer becomes one short line', () {
      expect(GeoRules.addressFromReverse(reverseJson), 'Lotus Court, 12 Dr Annie Besant Road, Worli, Mumbai, 400018');
    });

    test('an error answer or bad json gives null', () {
      expect(GeoRules.addressFromReverse('{"error":"Unable to geocode"}'), isNull);
      expect(GeoRules.addressFromReverse('not json'), isNull);
    });

    test('with no address parts it uses the first words of the display name', () {
      expect(GeoRules.addressFromReverse('{"display_name":"A, B, C, D, E, F"}'), 'A, B, C, D');
    });

    test('search answer becomes places with coordinates, at most 5', () {
      final body = jsonEncode([
        for (var i = 0; i < 7; i++)
          {
            'lat': '19.01${i}0',
            'lon': '72.82$i',
            'display_name': 'Place $i',
            'address': {'road': 'Road $i', 'city': 'Mumbai'},
          },
      ]);
      final places = GeoRules.placesFromSearch(body);
      expect(places.length, 5);
      expect(places.first.address, 'Road 0, Mumbai');
      expect(places.first.lat, closeTo(19.010, 1e-9));
      expect(places.first.lng, closeTo(72.820, 1e-9));
      expect(GeoRules.placesFromSearch('garbage'), isEmpty);
    });
  });

  group('road routes', () {
    test('OSRM answer gives points in lat,lng order, km and minutes', () {
      final r = RoadRoute.parse(osrmOk)!;
      expect(r.points.first, const LatLng(19.01, 72.82));
      expect(r.points.length, 3);
      expect(r.km, closeTo(12.4005, 1e-6));
      expect(r.minutes, closeTo(33, 1e-9));
    });

    test('no route or a bad body gives null', () {
      expect(RoadRoute.parse('{"code":"NoRoute"}'), isNull);
      expect(RoadRoute.parse('oops'), isNull);
    });

    test('the request lists longitude,latitude pairs in order', () {
      final uri = GeoRules.osrmRoute([const LatLng(19.01, 72.82), const LatLng(19.02, 72.83)]);
      expect(uri.path, endsWith('/72.820000,19.010000;72.830000,19.020000'));
      expect(uri.queryParameters['geometries'], 'geojson');
    });

    test('the route key changes when the order changes', () {
      const a = LatLng(19.01, 72.82), b = LatLng(19.02, 72.83);
      expect(GeoRules.routeKey([a, b]), isNot(GeoRules.routeKey([b, a])));
      expect(GeoRules.routeKey([a, b]), GeoRules.routeKey([a, b]));
    });
  });

  group('google maps links', () {
    test('directions go to the exact coordinates', () {
      final u = GeoRules.directionsTo(const LatLng(19.0176, 72.8172));
      expect(u.host, 'www.google.com');
      expect(u.queryParameters['destination'], '19.0176,72.8172');
    });

    test('a customer without a pin is searched by address text', () {
      expect(GeoRules.searchAddress('Flat 7, Lotus Court').queryParameters['query'], 'Flat 7, Lotus Court');
    });

    test('the whole round ends at the last stop with the others as waypoints', () {
      final u = GeoRules.wholeRound([const LatLng(1, 1), const LatLng(2, 2), const LatLng(3, 3)])!;
      expect(u.queryParameters['destination'], '3.0,3.0');
      expect(u.queryParameters['waypoints'], '1.0,1.0|2.0,2.0');
      expect(GeoRules.wholeRound(const []), isNull);
      expect(GeoRules.wholeRound([const LatLng(1, 1)])!.queryParameters.containsKey('waypoints'), isFalse);
    });

    test('a round longer than ten stops is cut to the first ten', () {
      final many = [for (var i = 1; i <= 14; i++) LatLng(i.toDouble(), i.toDouble())];
      final u = GeoRules.wholeRound(many)!;
      expect(u.queryParameters['destination'], '10.0,10.0');
      expect(u.queryParameters['waypoints']!.split('|').length, 9);
    });
  });

  group('GeoService', () {
    test('search sends the query and reads the places', () async {
      Uri? seen;
      final svc = GeoService(
        client: MockClient((req) async {
          seen = req.url;
          return http.Response(jsonEncode([{'lat': '19.0', 'lon': '72.8', 'display_name': 'Worli, Mumbai'}]), 200);
        }),
      );
      final found = await svc.search('worli');
      expect(found.single.lat, 19.0);
      expect(seen!.host, 'nominatim.openstreetmap.org');
      expect(seen!.queryParameters['q'], 'worli');
      expect(seen!.queryParameters['countrycodes'], 'in');
    });

    test('a very short search makes no request', () async {
      var calls = 0;
      final svc = GeoService(
        client: MockClient((_) async {
          calls++;
          return http.Response('[]', 200);
        }),
      );
      expect(await svc.search('ab'), isEmpty);
      expect(calls, 0);
    });

    test('network trouble gives null or empty and never throws', () async {
      final svc = GeoService(client: MockClient((_) async => throw http.ClientException('offline')));
      expect(await svc.search('worli'), isEmpty);
      expect(await svc.addressAt(worli), isNull);
      expect(await svc.roadRoute([worli, GeoRules.hub]), isNull);
      final busy = GeoService(client: MockClient((_) async => http.Response('busy', 503)));
      expect(await busy.addressAt(worli), isNull);
    });

    test('a road route is remembered, a failure is not', () async {
      var calls = 0;
      var fail = true;
      final svc = GeoService(
        client: MockClient((_) async {
          calls++;
          if (fail) return http.Response('busy', 503);
          return http.Response(osrmOk, 200);
        }),
      );
      final stops = [GeoRules.hub, worli];
      expect(await svc.roadRoute(stops), isNull); // failed, so it is asked again next time
      fail = false;
      expect((await svc.roadRoute(stops))!.points.length, 3);
      expect((await svc.roadRoute(stops))!.points.length, 3); // served from memory
      expect(calls, 2);
    });

    test('fewer than two points is not a route', () async {
      final svc = GeoService(client: MockClient((_) async => http.Response('', 200)));
      expect(await svc.roadRoute([worli]), isNull);
    });
  });

  group('profile and stops carry the pinned location', () {
    test('a profile reads and writes lat and lng', () {
      final p = Profile.fromMap('900', {'name': 'A', 'role': 'consumer', 'lat': 19.01, 'lng': 72.82});
      expect(p.hasLocation, isTrue);
      expect(p.toMap()['lat'], 19.01);
      final old = Profile.fromMap('901', {'name': 'B', 'role': 'consumer', 'address': 'Somewhere'});
      expect(old.hasLocation, isFalse);
      expect(old.lat, isNull);
    });

    test('a stop keeps its customer\'s pin and exposes a point', () {
      const milk = Product(id: 'milk', name: 'Cow Milk', unit: '500 ml', price: 60, category: 'milk');
      final c = Profile.fromMap('900', {'name': 'A', 'role': 'consumer', 'lat': 19.01, 'lng': 72.82, 'address': 'x'});
      final none = Profile.fromMap('901', {'name': 'B', 'role': 'consumer', 'address': 'y'});
      Subscription sub(String who) => Subscription(
        id: '${who}_s',
        customerId: who,
        productId: 'milk',
        frequency: Frequency.daily,
        qty: 1,
        startDay: '2026-12-01',
      );
      final stops = StopBuilder.build(
        day: '2026-12-10',
        customers: [c, none],
        subs: [sub('900'), sub('901')],
        addOns: const [],
        deliveries: const [],
        products: {'milk': milk},
      );
      expect(stops.length, 2);
      expect(stops.first.point, const LatLng(19.01, 72.82));
      expect(stops.last.point, isNull);
      expect(stops.first, isA<Stop>());
    });
  });

  group('wizard needs a pinned location', () {
    const milk = Product(id: 'milk', name: 'Cow Milk', unit: '500 ml', price: 60, category: 'milk');

    SubscriptionWizardCubit atAddressStep({required bool located}) => SubscriptionWizardCubit(
          product: milk,
          firstDay: '2026-12-11',
          address: 'Flat 7, Lotus Court',
          located: located,
        )
          ..pickCadence(Cadence.everyDay)
          ..next()
          ..next()
          ..pickLength(PlanLength.options.first)
          ..next()
          ..pickStart('2026-12-11')
          ..next();

    test('an address typed long ago without a pin blocks Next until it is pinned', () {
      final w = atAddressStep(located: false);
      expect(w.state.step, 4);
      expect(w.state.canContinue, isFalse);
      w.setAddress('Flat 7, Lotus Court', located: true);
      expect(w.state.canContinue, isTrue);
    });

    test('a pinned address lets the customer carry on', () {
      expect(atAddressStep(located: true).state.canContinue, isTrue);
    });
  });
}
