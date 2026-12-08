import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../repositories/catalog_repository.dart';
import '../cubit/settings_cubit.dart';
import 'admin_widgets.dart';

/// Order cutoff, rider lockout and offline grace time.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => SettingsCubit(c.read<CatalogRepository>()),
        child: BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, s) {
            if (s.loading) return const LoadingView();
            if (s.error != null) return ErrorView(s.error!);
            final cubit = context.read<SettingsCubit>();
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SectionHeader(title: 'Settings', subtitle: 'All times are Indian Standard Time (IST).'),
                _TimeCard(
                  icon: Icons.lock_clock,
                  title: 'Order cutoff',
                  time: clock(s.cutoffHour, s.cutoffMinute),
                  explanation: 'After this time every evening, tomorrow\'s orders are locked. A customer who skips or changes '
                      'something later has it apply from the day after tomorrow. The demand sheet shows LOCKED.',
                  onChange: () async {
                    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: s.cutoffHour, minute: s.cutoffMinute));
                    if (t != null) cubit.setCutoff(t);
                  },
                ),
                const SizedBox(height: 12),
                _TimeCard(
                  icon: Icons.two_wheeler,
                  title: 'Rider lockout',
                  time: clock(s.lockoutHour, s.lockoutMinute),
                  explanation: 'After this time in the morning, riders can no longer mark a stop Delivered. Stops nobody marked '
                      'become "Not delivered: missed window" and the customer is not charged. The server checks this, not the phone.',
                  onChange: () async {
                    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: s.lockoutHour, minute: s.lockoutMinute));
                    if (t != null) cubit.setLockout(t);
                  },
                ),
                const SizedBox(height: 12),
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.wifi_off, color: AppColors.green),
                        const SizedBox(width: 8),
                        const Expanded(child: Text('Offline grace', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                        Text('${s.graceMinutes} min', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.green)),
                      ]),
                      const SizedBox(height: 4),
                      const Text(
                        'A rider with no signal may still sync a delivery marked before the lockout. This is how many minutes '
                        'after the lockout we accept it. The phone clock is checked against the server, so winding it back does not help.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                      Slider(
                        value: s.graceMinutes.toDouble(),
                        min: 0,
                        max: 180,
                        divisions: 36,
                        label: '${s.graceMinutes} min',
                        onChanged: (v) => cubit.setGrace(v.round()),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: s.changed
                      ? () => guarded(context, cubit.save, success: 'Settings saved')
                      : null,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(s.changed ? 'Save settings' : 'No changes to save'),
                ),
              ],
            );
          },
        ),
      );
}

class _TimeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String time;
  final String explanation;
  final VoidCallback onChange;
  const _TimeCard({required this.icon, required this.title, required this.time, required this.explanation, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: AppColors.green),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
            Text(time, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.green)),
          ]),
          const SizedBox(height: 4),
          Text(explanation, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 12),
          OutlinedButton.icon(style: compactOutlined, onPressed: onChange, icon: const Icon(Icons.schedule), label: const Text('Change time')),
        ],
      ),
    );
  }
}
