import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/geo.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import '../../../repositories/geo_service.dart';
import '../../location/map_widgets.dart';
import '../cubit/rider_cubit.dart';
import '../cubit/rider_state.dart';
import 'rider_links.dart';
import 'rider_style.dart';

/// The Map tab: today's round on a map. Numbered pins match the numbers on the
/// Route tab, the line is the road route through the stops still to deliver,
/// and the card at the bottom has Navigate for the chosen stop. Stops whose
/// customer never pinned a location are listed but cannot be drawn.
class RouteMapTab extends StatefulWidget {
  const RouteMapTab({super.key});

  @override
  State<RouteMapTab> createState() => _RouteMapTabState();
}

class _RouteMapTabState extends State<RouteMapTab> {
  final _map = MapController();
  String? _selected; // customer id the rider tapped
  String _key = ''; // the stops the current road route was asked for
  RoadRoute? _road;
  bool _loadingRoute = false;
  bool _mapReady = false;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  /// Where the round continues from: the last delivered door, else the hub.
  LatLng _origin(RiderState state) {
    Stop? last;
    for (final s in state.stops) {
      final r = s.record;
      if (r != null && r.status == DeliveryStatus.delivered && s.point != null) {
        if (last == null || (r.clientAt ?? DateTime(0)).isAfter(last.record!.clientAt ?? DateTime(0))) last = s;
      }
    }
    return last?.point ?? GeoRules.hub;
  }

  /// The stops the rider still has to reach, in route order, that have a pin.
  List<Stop> _remaining(RiderState state) =>
      [for (final s in state.stops) if (s.record == null && state.windowOpen && s.point != null) s];

  void _syncRoute(List<LatLng> path) {
    final key = GeoRules.routeKey(path);
    if (key == _key) return;
    _key = key;
    // Ask after this frame; the road service is slow and must not block painting.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || key != _key) return;
      setState(() {
        _road = null;
        _loadingRoute = path.length >= 2;
      });
      if (path.length < 2) return;
      final road = await context.read<GeoService>().roadRoute(path);
      if (!mounted || key != _key) return;
      setState(() {
        _road = road;
        _loadingRoute = false;
      });
    });
  }

  void _select(Stop stop) {
    setState(() => _selected = stop.customerId);
    final p = stop.point;
    if (p != null && _mapReady) _map.move(p, _map.camera.zoom < 15 ? 15 : _map.camera.zoom);
  }

  void _fit(List<LatLng> all) {
    if (!_mapReady || all.isEmpty) return;
    if (all.length == 1) {
      _map.move(all.first, 16);
    } else {
      _map.fitCamera(CameraFit.coordinates(coordinates: all, padding: const EdgeInsets.fromLTRB(40, 40, 40, 60), maxZoom: 17));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<RiderCubit, RiderState>(builder: (context, state) {
          if (!state.loaded) return const Center(child: CircularProgressIndicator());
          final pinned = [for (final s in state.stops) if (s.point != null) s];
          if (state.stops.isEmpty) return _empty('No stops today', 'Nothing is assigned to your route today.');
          if (pinned.isEmpty) {
            return _empty('No map pins yet', 'None of today\'s customers has pinned a location. Use Navigate on the Route tab to search by address.');
          }
          final remaining = _remaining(state);
          final origin = _origin(state);
          final path = [origin, for (final s in remaining) s.point!];
          _syncRoute(remaining.isEmpty ? const [] : path);

          final next = remaining.isEmpty ? null : remaining.first;
          final chosen = state.stops.where((s) => s.customerId == _selected).firstOrNull ?? next ?? pinned.first;
          final all = [origin, for (final s in pinned) s.point!];
          return Column(children: [
            _summary(state, remaining, path),
            Expanded(child: _mapView(state, pinned, remaining, next, chosen, path, all)),
            _chips(state, chosen),
            _stopCard(context, state, chosen),
          ]);
        }),
      ),
    );
  }

  Widget _empty(String title, String text) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.map_outlined, size: 56, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(title, style: RiderText.title),
            const SizedBox(height: 6),
            Text(text, textAlign: TextAlign.center, style: RiderText.small.copyWith(color: AppColors.muted)),
          ]),
        ),
      );

  // ---- top strip: distance, time, open in Google Maps ----

  Widget _summary(RiderState state, List<Stop> remaining, List<LatLng> path) {
    String line;
    if (remaining.isEmpty) {
      line = state.windowOpen ? 'All stops done' : 'Window closed';
    } else if (_road != null) {
      line = '${remaining.length} stops · ${_road!.km.toStringAsFixed(1)} km · about ${_road!.minutes.round()} min';
    } else if (_loadingRoute) {
      line = '${remaining.length} stops · planning the road route…';
    } else {
      var km = 0.0;
      for (var i = 1; i < path.length; i++) {
        km += GeoRules.distanceKm(path[i - 1], path[i]);
      }
      line = '${remaining.length} stops · about ${km.toStringAsFixed(1)} km in a straight line';
    }
    final whole = GeoRules.wholeRound([for (final s in remaining) s.point!]);
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Today\'s route', style: RiderText.title.copyWith(fontSize: 19)),
            Text(line, style: RiderText.tiny),
          ]),
        ),
        if (whole != null)
          TextButton.icon(
            onPressed: () => openLink(context, whole, 'Could not open maps. Check your connection.'),
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('Google Maps'),
          ),
      ]),
    );
  }

  // ---- the map ----

  Widget _mapView(RiderState state, List<Stop> pinned, List<Stop> remaining, Stop? next, Stop chosen, List<LatLng> path, List<LatLng> all) {
    final line = _road?.points ?? (path.length >= 2 ? path : const <LatLng>[]);
    final dashed = _road == null;
    return Stack(children: [
      FlutterMap(
        mapController: _map,
        options: MapOptions(
          initialCameraFit: CameraFit.coordinates(coordinates: all, padding: const EdgeInsets.fromLTRB(40, 40, 40, 60), maxZoom: 16.5),
          minZoom: 9,
          maxZoom: 19,
          onMapReady: () => _mapReady = true,
        ),
        children: [
          ...osmLayers(),
          if (line.length >= 2)
            PolylineLayer(polylines: [
              Polyline(
                points: line,
                strokeWidth: 5,
                color: AppColors.navy.withValues(alpha: 0.85),
                borderStrokeWidth: 1.5,
                borderColor: Colors.white,
                pattern: dashed ? StrokePattern.dashed(segments: [10, 8]) : const StrokePattern.solid(),
              ),
            ]),
          MarkerLayer(markers: [
            Marker(point: _origin(state), width: 34, height: 34, child: const HubPin()),
            for (final s in pinned) _pin(state, s, next, chosen),
          ]),
        ],
      ),
      Positioned(
        right: 12,
        top: 12,
        child: FloatingActionButton.small(
          heroTag: 'fit-route',
          tooltip: 'Show the whole route',
          backgroundColor: Colors.white,
          foregroundColor: AppColors.navy,
          onPressed: () => _fit(all),
          child: const Icon(Icons.fit_screen),
        ),
      ),
      if (_road == null && !_loadingRoute && remaining.length >= 2)
        const Positioned(
          left: 12,
          top: 12,
          child: _MapNote('Road route unavailable. Dashed line joins the stops in order.'),
        ),
    ]);
  }

  Marker _pin(RiderState state, Stop s, Stop? next, Stop chosen) {
    final status = state.statusOf(s);
    final isChosen = s.customerId == chosen.customerId;
    final size = isChosen ? 46.0 : 36.0;
    return Marker(
      point: s.point!,
      width: size,
      height: size,
      child: GestureDetector(
        onTap: () => _select(s),
        child: NumberPin(
          number: state.stops.indexOf(s) + 1,
          done: status == DeliveryStatus.delivered,
          missed: status == DeliveryStatus.notDelivered,
          next: next != null && next.customerId == s.customerId,
        ),
      ),
    );
  }

  // ---- bottom: stop chips and the chosen stop ----

  Widget _chips(RiderState state, Stop chosen) {
    return Container(
      color: Colors.white,
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        itemCount: state.stops.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final s = state.stops[i];
          final on = s.customerId == chosen.customerId;
          return ChoiceChip(
            selected: on,
            showCheckmark: false,
            onSelected: (_) => _select(s),
            avatar: s.point == null ? const Icon(Icons.location_off_outlined, size: 16) : null,
            label: Text('${i + 1}  ${s.customerName.split(' ').first}'),
          );
        },
      ),
    );
  }

  Widget _stopCard(BuildContext context, RiderState state, Stop stop) {
    final status = state.statusOf(stop);
    final number = state.stops.indexOf(stop) + 1;
    final pinned = stop.point != null;
    return Material(
      color: Colors.white,
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('$number. ${stop.customerName}', style: RiderText.title.copyWith(fontSize: 19))),
            switch (status) {
              DeliveryStatus.delivered => const StatusChip.delivered(),
              DeliveryStatus.notDelivered => const StatusChip.notDelivered(),
              DeliveryStatus.pending => const StatusChip(text: 'To deliver', icon: Icons.schedule, color: AppColors.navy, background: AppColors.navyLight),
            },
          ]),
          const SizedBox(height: 2),
          Text(stop.address, maxLines: 2, overflow: TextOverflow.ellipsis, style: RiderText.small.copyWith(color: AppColors.muted)),
          if (!pinned)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('No map pin. Navigate will search by the address text.', style: RiderText.tiny.copyWith(color: AppColors.rust)),
            ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => navigateToStop(context, stop),
                icon: const Icon(Icons.navigation),
                label: const Text('Navigate'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => callCustomer(context, stop.customerId),
                icon: const Icon(Icons.call_outlined),
                label: const Text('Call'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _MapNote extends StatelessWidget {
  final String text;
  const _MapNote(this.text);

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(10)),
          child: Text(text, style: RiderText.tiny),
        ),
      );
}
