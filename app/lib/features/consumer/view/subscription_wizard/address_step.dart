import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/geo.dart';
import '../../../../core/theme.dart';
import '../../../location/location_picker_page.dart';
import '../../../location/map_widgets.dart';
import '../../cubit/profile_cubit.dart';
import '../../cubit/wizard_state.dart';
import '../common.dart';
import 'wizard_widgets.dart';

/// Step 5: where to deliver. The customer pins the spot on a map (or finds it
/// with search / GPS) and the rider is later guided to exactly that point.
/// Next stays blocked until there is an address with a pinned location.
class AddressStep extends StatelessWidget {
  final WizardState state;
  const AddressStep({super.key, required this.state});

  Future<void> _choose(BuildContext context) => chooseDeliveryLocation(context);

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileCubit>().state.profile;
    final has = state.hasAddress;
    final pinned = state.located && profile.hasLocation;
    return StepLayout(
      title: 'Where should we deliver?',
      hint: 'Pin your door on the map so your rider can find you.',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: pinned ? AppColors.line : AppColors.gold, width: pinned ? 1.2 : 1.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (pinned) ...[
              MiniMap(point: LatLng(profile.lat!, profile.lng!)),
              const SizedBox(height: 14),
            ],
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.navyLight,
                  child: Icon(pinned ? Icons.home_outlined : Icons.add_location_alt_outlined, color: AppColors.navy),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pinned ? 'Home' : 'Choose delivery location',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
                      Text(
                        !has
                            ? 'We need your location to deliver your milk.'
                            : (pinned ? state.address : '${state.address}\nPlease pin this address on the map.'),
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _choose(context),
                icon: Icon(pinned ? Icons.edit_location_alt_outlined : Icons.map_outlined),
                label: Text(pinned ? 'Change location' : 'Choose on map'),
                style: FilledButton.styleFrom(minimumSize: const Size(64, 50)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the map picker for the signed-in customer and saves what they confirm
/// (address text and coordinates) to their profile.
Future<void> chooseDeliveryLocation(BuildContext context) async {
  final cubit = context.read<ProfileCubit>();
  final p = cubit.state.profile;
  final place = await LocationPickerPage.open(
    context,
    initial: p.hasLocation ? Place(address: p.address, lat: p.lat!, lng: p.lng!) : null,
  );
  if (place == null) return;
  final error = await cubit.saveLocation(place);
  if (context.mounted) showMsg(context, error ?? 'Delivery location saved.');
}
