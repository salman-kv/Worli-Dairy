import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/geo.dart';
import '../../../models/delivery.dart';

/// Opens a link in another app (Google Maps, the phone dialler). Tells the
/// rider with a SnackBar when nothing could open it.
Future<void> openLink(BuildContext context, Uri uri, String failure) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  messenger.showSnackBar(SnackBar(content: Text(failure)));
}

/// Turn-by-turn directions to the customer's pinned door. A customer with no
/// pin (an older account) falls back to searching the address text.
Future<void> navigateToStop(BuildContext context, Stop stop) {
  final p = stop.point;
  return openLink(
    context,
    p == null ? GeoRules.searchAddress(stop.address) : GeoRules.directionsTo(p),
    'Could not open maps. Check your connection.',
  );
}

/// Opens the phone app with the customer's number ready to dial.
Future<void> callCustomer(BuildContext context, String phone) =>
    openLink(context, Uri(scheme: 'tel', path: phone), 'Could not open the phone app. The number is $phone.');
