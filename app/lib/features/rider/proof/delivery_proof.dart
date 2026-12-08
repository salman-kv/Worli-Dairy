import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

/// What the rider attached to a delivery: an optional photo, a GPS fix (if we
/// could get one) and the empty bottles collected. The timestamp is added by
/// the cubit when it saves.
class DeliveryProof {
  final double? lat;
  final double? lng;
  final String? photo; // small base64 image
  final int bottles;

  const DeliveryProof({this.lat, this.lng, this.photo, this.bottles = 0});
}

/// Helpers that talk to the camera and the GPS. Both return null on any
/// failure, because a missing photo or GPS must never stop a delivery.
class ProofHelper {
  /// Opens the camera. Small and compressed so it fits in a Firestore document.
  static Future<String?> takePhoto() async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 40, maxWidth: 600);
      if (file == null) return null;
      return base64Encode(await file.readAsBytes());
    } catch (_) {
      return null;
    }
  }

  /// Current GPS position, or null if the permission, the GPS or the time ran out.
  static Future<Position?> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return null;
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 8)),
      );
    } catch (_) {
      return null;
    }
  }
}
