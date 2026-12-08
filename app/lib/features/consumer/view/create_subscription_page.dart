import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../core/ist_time.dart';
import '../../../core/offer_rules.dart';
import '../../../core/schedule_rules.dart';
import '../../../core/theme.dart';
import '../../../models/money.dart';
import '../../../models/product.dart';
import '../../../models/subscription.dart';
import '../cubit/plans_cubit.dart';
import '../cutoff_text.dart';
import 'common.dart';
import 'entrance.dart';
import 'shop_subscription_parts.dart';

/// Create a subscription: product, quantity, frequency, start date.
/// A live trial offer and its saving are shown BEFORE the customer confirms.
class CreateSubscriptionPage extends StatefulWidget {
  final Product? product;
  const CreateSubscriptionPage({super.key, this.product});

  /// Opens the page. The cubit is passed along because pushed pages sit
  /// outside the shell's widget tree.
  static void open(BuildContext context, {Product? product}) {
    final cubit = context.read<PlansCubit>();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => BlocProvider.value(value: cubit, child: CreateSubscriptionPage(product: product)),
    ));
  }

  @override
  State<CreateSubscriptionPage> createState() => _CreateSubscriptionPageState();
}

class _CreateSubscriptionPageState extends State<CreateSubscriptionPage> {
  Product? _product;
  int _qty = 1;
  Frequency _frequency = Frequency.daily;
  final Set<int> _weekdays = {};
  String? _startDay; // null = first editable day
  bool _busy = false;

  Future<void> _pickDate(String firstId) async {
    final first = IstTime.parseDay(firstId);
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(first.year, first.month, first.day),
      firstDate: DateTime(first.year, first.month, first.day),
      lastDate: DateTime(first.year + 1, first.month, first.day),
      helpText: 'Start date. Earliest: ${prettyDay(firstId)}',
    );
    if (picked != null) setState(() => _startDay = IstTime.dayId(DateTime.utc(picked.year, picked.month, picked.day)));
  }

  /// The trial saving for the current choices, or null when no offer applies.
  ({Offer offer, int saving, int deliveries})? _trial(PlansState state, Product p, String startDay) {
    final offer = state.trialOffer;
    if (offer == null) return null;
    // Count the delivery days inside the trial window for this frequency.
    final plan = Subscription(
        id: '', customerId: '', productId: p.id, qty: _qty, frequency: _frequency, weekdays: _weekdays.toList(), startDay: startDay);
    var deliveries = 0;
    for (var i = 0; i < offer.trialDays; i++) {
      final day = IstTime.dayId(IstTime.addDays(IstTime.parseDay(startDay), i));
      if (ScheduleRules.isScheduled(plan, day)) deliveries++;
    }
    return (offer: offer, saving: OfferRules.trialDiscount(offer, p.price * _qty) * deliveries, deliveries: deliveries);
  }

  Future<void> _confirm(PlansState state, Product p, String startDay, Offer? offer) async {
    if (_frequency == Frequency.weekdays && _weekdays.isEmpty) {
      showMsg(context, 'Pick at least one weekday.');
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    final error = await context.read<PlansCubit>().create(
          product: p,
          qty: _qty,
          frequency: _frequency,
          weekdays: _weekdays.toList()..sort(),
          startDay: startDay,
          trialOffer: offer,
        );
    if (!mounted) return;
    if (error != null) {
      setState(() => _busy = false);
      showMsg(context, error);
      return;
    }
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text('Subscription started. First delivery: ${prettyDay(startDay)}.')));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PlansCubit>().state;
    final products = state.activeProducts;
    final now = DateTime.now();
    final firstId = firstEditableId(now, state.settings);
    var startDay = _startDay ?? firstId;
    if (startDay.compareTo(firstId) < 0) startDay = firstId; // the cutoff passed while this page was open
    // Default to a milk product: a daily subscription to ghee makes little sense.
    final milk = products.where((p) => p.category == 'milk');
    final fallback = milk.isNotEmpty ? milk.first : (products.isEmpty ? null : products.first);
    final product = _product ?? widget.product ?? fallback;
    final trial = product == null ? null : _trial(state, product, startDay);

    return Scaffold(
      appBar: titleBar('New subscription', back: true),
      body: product == null
          ? const LoadingOrError(loading: false, error: 'No products are available right now.')
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                enter(0, _productCard(products, product)),
                const SizedBox(height: 14),
                enter(1, SectionCard(title: 'Quantity per delivery', child: QtyStepper(value: _qty, onChanged: (v) => setState(() => _qty = v)))),
                const SizedBox(height: 14),
                enter(2, _frequencyCard()),
                const SizedBox(height: 14),
                enter(3, _startCard(firstId, startDay, now, state)),
                if (trial != null) ...[
                  const SizedBox(height: 14),
                  InfoBanner(
                    icon: Icons.local_offer,
                    color: AppColors.gold,
                    background: AppColors.goldLight,
                    text: 'First ${trial.offer.trialDays} days at ${rupees(trial.offer.trialDayPrice)}/day, '
                        'you save ${rupees(trial.saving)}'
                        '${trial.deliveries < trial.offer.trialDays ? ' (${trial.deliveries} deliveries in that time)' : ''}.',
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _busy ? null : () => _confirm(state, product, startDay, trial?.offer),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  child: Text(_busy ? 'Starting...' : 'Confirm subscription'),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(14)),
                  child: Text(
                    'Each delivery costs ${rupees(product.price * _qty)} from your wallet. You can skip, pause or cancel any time.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted, fontSize: 14),
                  ),
                ),
              ],
            ),
    );
  }

  /// Photo of the chosen product above the product dropdown.
  Widget _productCard(List<Product> products, Product product) {
    return SectionCard(
      title: 'Product',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 170, child: ProductPhoto(product: product, height: 170, radius: 16)),
          const SizedBox(height: 14),
          DropdownButtonFormField<Product>(
            isExpanded: true,
            initialValue: products.firstWhere((p) => p.id == product.id, orElse: () => product),
            items: [for (final p in products) DropdownMenuItem(value: p, child: Text('${p.title}  (${rupees(p.price)})', overflow: TextOverflow.ellipsis))],
            onChanged: (p) => setState(() => _product = p),
          ),
        ],
      ),
    );
  }

  Widget _frequencyCard() {
    return SectionCard(
      title: 'How often',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FrequencyPills(value: _frequency, onChanged: (f) => setState(() => _frequency = f)),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _frequency != Frequency.weekdays
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WeekdayPills(selected: _weekdays, onToggle: (d, on) => setState(() => on ? _weekdays.add(d) : _weekdays.remove(d))),
                        if (_weekdays.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text('Pick at least one weekday.', style: TextStyle(color: AppColors.red, fontSize: 14)),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _startCard(String firstId, String startDay, DateTime now, PlansState state) {
    return SectionCard(
      title: 'Start date',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OutlinedButton.icon(onPressed: () => _pickDate(firstId), icon: const Icon(Icons.calendar_today, size: 20), label: Text(longDay(startDay))),
          const SizedBox(height: 10),
          Text(
            startDay == firstId ? appliesText(now, state.settings) : 'Your first delivery is on ${prettyDay(startDay)}.',
            style: const TextStyle(fontSize: 15, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
