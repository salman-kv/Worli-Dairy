import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/geo.dart';
import '../../core/theme.dart';

/// The shared map background: OpenStreetMap tiles (free, no key) plus the
/// credit OpenStreetMap asks for.
List<Widget> osmLayers() => [
      TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        userAgentPackageName: 'com.worlidairy.worli_dairy',
        maxNativeZoom: 19,
      ),
      SimpleAttributionLayer.singleLink(text: '© OpenStreetMap contributors', textStyle: const TextStyle(fontSize: 10, color: Colors.black87), backgroundColor: Colors.white70),
    ];

/// A drop pin whose tip sits exactly on its point (wrap in a [Marker] with
/// `alignment: Alignment.topCenter` and a [height] equal to [size]).
class PinIcon extends StatelessWidget {
  final double size;
  final Color color;
  const PinIcon({super.key, this.size = 46, this.color = AppColors.red});

  @override
  Widget build(BuildContext context) => Icon(Icons.location_on, size: size, color: color, shadows: const [
        Shadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 2)),
      ]);
}

/// A round numbered badge for a stop on the route map.
class NumberPin extends StatelessWidget {
  final int number;
  final bool done;
  final bool next;
  final bool missed;
  const NumberPin({super.key, required this.number, this.done = false, this.next = false, this.missed = false});

  @override
  Widget build(BuildContext context) {
    final fill = done ? AppColors.success : (missed ? AppColors.red : (next ? AppColors.gold : AppColors.navy));
    final text = next ? AppColors.navy : Colors.white;
    return Container(
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: next ? 3 : 2),
        boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 5, offset: Offset(0, 2))],
      ),
      alignment: Alignment.center,
      child: done || missed
          ? Icon(done ? Icons.check : Icons.close, size: 18, color: Colors.white)
          : Text('$number', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: text)),
    );
  }
}

/// The dairy hub on the route map.
class HubPin extends StatelessWidget {
  const HubPin({super.key});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.rust,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 5, offset: Offset(0, 2))],
        ),
        child: const Icon(Icons.warehouse_outlined, size: 18, color: Colors.white),
      );
}

/// A small map that cannot be dragged, showing one customer's pinned door.
class MiniMap extends StatelessWidget {
  final LatLng point;
  final double height;
  const MiniMap({super.key, required this.point, this.height = 150});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: point,
            initialZoom: 16,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
          ),
          children: [
            ...osmLayers(),
            MarkerLayer(markers: [
              Marker(point: point, width: 44, height: 44, alignment: Alignment.topCenter, child: const PinIcon(size: 44)),
            ]),
          ],
        ),
      ),
    );
  }
}

/// "3.2 km from the Worli hub" for a point, or a warning when it is too far.
String distanceFromHub(LatLng p) => '${GeoRules.distanceKm(GeoRules.hub, p).toStringAsFixed(1)} km from the Worli hub';
