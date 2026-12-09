import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../core/brand.dart';
import '../../core/geo.dart';
import '../../core/theme.dart';
import '../../repositories/geo_service.dart';
import 'map_widgets.dart';

/// Choose the delivery location on a map.
///
/// The pin stays in the middle of the screen and the customer moves the map
/// under it. The street address under the map is looked up for that point and
/// can be edited. Search finds a place by name, and the target button jumps to
/// the phone's GPS. Pops with the confirmed [Place], or null if they back out.
class LocationPickerPage extends StatefulWidget {
  final Place? initial;
  const LocationPickerPage({super.key, this.initial});

  /// Opens the picker and returns what the customer confirmed.
  static Future<Place?> open(BuildContext context, {Place? initial}) =>
      Navigator.of(context).push<Place>(MaterialPageRoute(builder: (_) => LocationPickerPage(initial: initial)));

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  final _map = MapController();
  final _searchText = TextEditingController();
  late final TextEditingController _address = TextEditingController(text: widget.initial?.address ?? '');
  final _flat = TextEditingController();
  late LatLng _center = widget.initial?.point ?? GeoRules.hub;
  Timer? _reverseTimer;
  Timer? _searchTimer;
  List<Place> _results = const [];
  bool _searching = false;
  bool _searched = false; // a search finished, so "no match" can be shown
  bool _looking = false; // reverse lookup in progress
  bool _lookupFailed = false;
  bool _locating = false;
  int _lookupSeq = 0; // a slow answer for an older pin position is ignored
  late bool _touched = widget.initial != null; // the customer has chosen a spot, so Confirm is allowed

  GeoService get _geo => context.read<GeoService>();
  bool get _inArea => GeoRules.inServiceArea(_center);
  bool get _canConfirm => _touched && _inArea && _address.text.trim().isNotEmpty && !_looking;

  @override
  void initState() {
    super.initState();
    // A first-time pick starts from where the phone is, if it will say.
    if (widget.initial == null) WidgetsBinding.instance.addPostFrameCallback((_) => _useMyLocation(quiet: true));
  }

  @override
  void dispose() {
    _reverseTimer?.cancel();
    _searchTimer?.cancel();
    _map.dispose();
    _searchText.dispose();
    _address.dispose();
    _flat.dispose();
    super.dispose();
  }

  // ---- moving the map ----

  void _onMoved(MapCamera camera, bool byUser) {
    _center = camera.center;
    if (!byUser) {
      // A programmatic move can fire while the map is still building.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
      return;
    }
    setState(() {
      _touched = true;
      _results = const [];
      _looking = true;
    });
    _reverseTimer?.cancel();
    _reverseTimer = Timer(const Duration(milliseconds: 700), _lookup);
  }

  Future<void> _lookup() async {
    final seq = ++_lookupSeq;
    final at = _center;
    setState(() {
      _looking = true;
      _lookupFailed = false;
    });
    final text = await _geo.addressAt(at);
    if (!mounted || seq != _lookupSeq) return;
    setState(() {
      _looking = false;
      if (text == null) {
        _lookupFailed = true;
      } else {
        _address.text = text;
        _flat.clear();
      }
    });
  }

  void _jumpTo(LatLng p, {double zoom = 17}) {
    _center = p;
    _map.move(p, zoom);
  }

  // ---- search ----

  void _onSearchChanged(String value) {
    _searchTimer?.cancel();
    if (value.trim().length < 3) {
      setState(() {
        _results = const [];
        _searched = false;
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    // Nominatim asks for at most one request a second, so wait for a pause in typing.
    _searchTimer = Timer(const Duration(milliseconds: 600), () async {
      final found = await _geo.search(value);
      if (!mounted || _searchText.text != value) return;
      setState(() {
        _results = found;
        _searching = false;
        _searched = true;
      });
    });
  }

  void _pick(Place p) {
    FocusScope.of(context).unfocus();
    _lookupSeq++; // drop any lookup still on its way
    setState(() {
      _touched = true;
      _results = const [];
      _searched = false;
      _searchText.clear();
      _address.text = p.address;
      _flat.clear();
      _looking = false;
      _lookupFailed = false;
    });
    _jumpTo(p.point);
  }

  // ---- GPS ----

  Future<void> _useMyLocation({bool quiet = false}) async {
    if (!mounted) return;
    setState(() => _locating = true);
    String? problem;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        problem = 'Location is switched off on this phone. Turn it on, or move the pin yourself.';
      } else {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
          problem = 'Location permission is off. You can still search or move the pin.';
        } else {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
          );
          if (!mounted) return;
          _touched = true;
          _jumpTo(LatLng(pos.latitude, pos.longitude));
          _lookup();
        }
      }
    } catch (_) {
      problem = 'Could not get your location. Search for it or move the pin.';
    }
    if (!mounted) return;
    setState(() => _locating = false);
    if (problem != null && !quiet) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  // ---- confirm ----

  void _confirm() {
    final flat = _flat.text.trim();
    final street = _address.text.trim();
    Navigator.pop(context, Place(address: flat.isEmpty ? street : '$flat, $street', lat: _center.latitude, lng: _center.longitude));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: titleBar('Delivery location', back: true),
      body: Column(
        children: [
          Expanded(child: _mapArea()),
          _panel(),
        ],
      ),
    );
  }

  Widget _mapArea() {
    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: _center,
            initialZoom: widget.initial == null ? 14 : 17,
            minZoom: 9,
            maxZoom: 19,
            onPositionChanged: (camera, byUser) => _onMoved(camera, byUser),
            onTap: (_, _) => FocusScope.of(context).unfocus(),
          ),
          children: [
            ...osmLayers(),
            CircleLayer(circles: [
              CircleMarker(
                point: GeoRules.hub,
                radius: GeoRules.radiusKm * 1000,
                useRadiusInMeter: true,
                color: AppColors.success.withValues(alpha: 0.06),
                borderColor: AppColors.success.withValues(alpha: 0.6),
                borderStrokeWidth: 2,
              ),
            ]),
          ],
        ),
        // The pin stays in the middle; its tip is the chosen point.
        const IgnorePointer(
          child: Center(
            child: Padding(padding: EdgeInsets.only(bottom: 46), child: PinIcon(size: 46)),
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          top: 12,
          child: _searchBox(),
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: FloatingActionButton.small(
            heroTag: 'my-location',
            tooltip: 'Use my current location',
            backgroundColor: Colors.white,
            foregroundColor: AppColors.navy,
            onPressed: _locating ? null : _useMyLocation,
            child: _locating
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
                : const Icon(Icons.my_location),
          ),
        ),
      ],
    );
  }

  Widget _searchBox() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          elevation: 3,
          borderRadius: BorderRadius.circular(14),
          child: TextField(
            controller: _searchText,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search area, building or landmark',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searching
                  ? const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2)))
                  : (_searchText.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: 'Clear',
                          onPressed: () {
                            _searchText.clear();
                            _onSearchChanged('');
                          },
                        )),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
        ),
        if (_results.isNotEmpty || (_searched && !_searching))
          Container(
            margin: const EdgeInsets.only(top: 6),
            constraints: const BoxConstraints(maxHeight: 240),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
            ),
            child: _results.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No match. Try a nearby landmark, or move the pin on the map.', style: TextStyle(color: AppColors.muted, fontSize: 15)),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    itemCount: _results.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.line),
                    itemBuilder: (_, i) => ListTile(
                      leading: const Icon(Icons.place_outlined, color: AppColors.navy),
                      title: Text(_results[i].address, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15)),
                      onTap: () => _pick(_results[i]),
                    ),
                  ),
          ),
      ],
    );
  }

  Widget _panel() {
    final inArea = _inArea;
    return Material(
      color: Colors.white,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.location_on, color: AppColors.red, size: 20),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      inArea ? 'Move the map so the pin is on your door' : 'Outside our delivery area',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: inArea ? AppColors.ink : AppColors.red),
                    ),
                  ),
                  if (_looking) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                ],
              ),
              if (!inArea) ...[
                const SizedBox(height: 6),
                Text(
                  'This spot is ${distanceFromHub(_center)}. We deliver within ${GeoRules.radiusKm.toStringAsFixed(0)} km (the green circle).',
                  style: const TextStyle(fontSize: 14, color: AppColors.muted, height: 1.3),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _flat,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Flat / floor / building (optional)', isDense: true),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _address,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Street address',
                  isDense: true,
                  helperText: _lookupFailed ? 'Could not look up the street name. Please type your address.' : null,
                  helperStyle: const TextStyle(color: AppColors.rust),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _canConfirm ? _confirm : null,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: const Text('Confirm this location'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
