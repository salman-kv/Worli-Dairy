import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/format.dart';
import '../../../core/shimmer.dart';
import '../../../core/theme.dart';
import '../../../models/delivery.dart';
import '../proof/delivery_proof.dart';
import 'rider_style.dart';

/// Bottom sheet to confirm a delivery: optional photo, GPS, empty bottles.
/// Returns the proof, or null if the rider cancelled.
Future<DeliveryProof?> showDeliverSheet(BuildContext context, Stop stop) {
  return showModalBottomSheet<DeliveryProof>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _DeliverSheet(stop: stop),
  );
}

class _DeliverSheet extends StatefulWidget {
  final Stop stop;
  const _DeliverSheet({required this.stop});

  @override
  State<_DeliverSheet> createState() => _DeliverSheetState();
}

class _DeliverSheetState extends State<_DeliverSheet> {
  late final Future<Position?> _location = ProofHelper.locate();
  String? _photo;
  int _bottles = 0;
  bool _busy = false;
  bool _photoFailed = false;

  Future<void> _takePhoto() async {
    final photo = await ProofHelper.takePhoto();
    if (!mounted) return;
    setState(() {
      _photoFailed = photo == null && _photo == null;
      _photo = photo ?? _photo;
    });
  }

  void _change(int by) {
    HapticFeedback.selectionClick();
    setState(() => _bottles += by);
  }

  Future<void> _confirm() async {
    setState(() => _busy = true);
    final pos = await _location; // already running since the sheet opened
    if (!mounted) return;
    Navigator.pop(context, DeliveryProof(lat: pos?.latitude, lng: pos?.longitude, photo: _photo, bottles: _bottles));
  }

  @override
  Widget build(BuildContext context) {
    final stop = widget.stop;
    // The Confirm button stays pinned at the bottom, in thumb reach, while the
    // rest scrolls if the screen is small or the text is large.
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Delivered to ${stop.customerName}', style: RiderText.title),
            const SizedBox(height: 6),
            Text(
              '${[for (final l in stop.lines) '${l.qty} x ${l.name}'].join(', ')}  (${rupees(stop.total)})',
              style: RiderText.body.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            _photoPart(),
            const SizedBox(height: 10),
            _locationLine(),
            const SizedBox(height: 16),
            const Text('Empty bottles collected', style: RiderText.body),
            const SizedBox(height: 10),
            _stepper(),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: FilledButton(
          onPressed: _busy ? null : _confirm,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(64),
            backgroundColor: RiderColors.done,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.line,
            disabledForegroundColor: AppColors.muted,
            textStyle: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 20, fontWeight: FontWeight.w700),
          ),
          child: BusyLabel(busy: _busy, label: 'Confirm delivered', busyLabel: 'Saving...', icon: Icons.check_circle, iconSize: 28),
        ),
      ),
    ]);
  }

  Widget _photoPart() {
    final photo = _photo;
    if (photo == null) {
      return Column(children: [
        OutlinedButton.icon(
          onPressed: _busy ? null : _takePhoto,
          icon: const Icon(Icons.photo_camera, size: 28),
          label: const Text('Take photo (optional)'),
        ),
        if (_photoFailed)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('No photo taken. You can still confirm.', style: RiderText.small),
          ),
      ]);
    }
    return Row(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(base64Decode(photo), width: 96, height: 96, fit: BoxFit.cover),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: OutlinedButton.icon(
          onPressed: _busy ? null : _takePhoto,
          icon: const Icon(Icons.refresh),
          label: const Text('Retake'),
        ),
      ),
    ]);
  }

  Widget _locationLine() {
    return FutureBuilder<Position?>(
      future: _location,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const InfoStrip(icon: Icons.gps_not_fixed, text: 'Getting GPS location...', color: AppColors.navy, background: AppColors.navyLight);
        }
        if (snap.data == null) {
          return const InfoStrip(icon: Icons.location_off, text: 'No GPS. Saved with the time only.');
        }
        return const InfoStrip(
          icon: Icons.location_on,
          text: 'GPS location and time will be saved.',
          color: RiderColors.done,
          background: RiderColors.doneLight,
        );
      },
    );
  }

  Widget _stepper() {
    return Row(children: [
      SizedBox(
        width: 72,
        height: 64,
        child: FilledButton.tonal(
          onPressed: _bottles > 0 && !_busy ? () => _change(-1) : null,
          style: FilledButton.styleFrom(minimumSize: const Size(72, 64)),
          child: const Icon(Icons.remove, size: 32),
        ),
      ),
      Expanded(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: FadeTransition(opacity: animation, child: child)),
          child: Text('$_bottles', key: ValueKey(_bottles), textAlign: TextAlign.center, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, color: AppColors.navy)),
        ),
      ),
      SizedBox(
        width: 72,
        height: 64,
        child: FilledButton.tonal(
          onPressed: _bottles < 99 && !_busy ? () => _change(1) : null,
          style: FilledButton.styleFrom(minimumSize: const Size(72, 64)),
          child: const Icon(Icons.add, size: 32),
        ),
      ),
    ]);
  }
}
