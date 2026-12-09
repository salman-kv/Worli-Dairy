import 'package:equatable/equatable.dart';

import '../../../core/format.dart';
import '../../../core/frequency_text.dart';
import '../../../core/ist_time.dart';
import '../../../core/offer_rules.dart';
import '../../../core/schedule_rules.dart';
import '../../../models/money.dart';
import '../../../models/product.dart';
import '../../../models/subscription.dart';
import 'wizard_options.dart';

const _keep = Object();

/// Everything the customer has chosen so far, and the numbers worked out from it.
class WizardState extends Equatable {
  static const lastStep = 5; // the review
  static const maxQty = 10;

  final Product product;
  final String firstDay; // first day a new plan can start
  final String address;
  final bool located; // the address has a pinned point on the map (older profiles may not)
  final int step;
  final int reached; // furthest step opened, so the sentence keeps its words
  final bool forward; // which way the step slide goes
  final bool fromReview; // jumped here from the review: Next goes straight back
  final Cadence? cadence;
  final List<int> customDays; // for Cadence.custom, sorted
  final int qty;
  final PlanLength? length;
  final String? startDay;

  const WizardState({
    required this.product,
    required this.firstDay,
    required this.address,
    this.located = true,
    this.step = 0,
    this.reached = 0,
    this.forward = true,
    this.fromReview = false,
    this.cadence,
    this.customDays = const [],
    this.qty = 1,
    this.length,
    this.startDay,
  });

  WizardState copyWith({
    String? firstDay,
    String? address,
    bool? located,
    int? step,
    int? reached,
    bool? forward,
    bool? fromReview,
    Cadence? cadence,
    List<int>? customDays,
    int? qty,
    PlanLength? length,
    Object? startDay = _keep,
  }) =>
      WizardState(
        product: product,
        firstDay: firstDay ?? this.firstDay,
        address: address ?? this.address,
        located: located ?? this.located,
        step: step ?? this.step,
        reached: reached ?? this.reached,
        forward: forward ?? this.forward,
        fromReview: fromReview ?? this.fromReview,
        cadence: cadence ?? this.cadence,
        customDays: customDays ?? this.customDays,
        qty: qty ?? this.qty,
        length: length ?? this.length,
        startDay: identical(startDay, _keep) ? this.startDay : startDay as String?,
      );

  // ---- what the customer picked, in the shape a Subscription stores ----

  Frequency get frequency => cadence?.frequency ?? Frequency.daily;
  int get everyDays => cadence?.everyDays ?? 2;
  List<int> get weekdays => cadence == Cadence.custom ? customDays : cadence?.days ?? const [];
  bool get hasAddress => address.trim().isNotEmpty;

  /// "every day", "on weekdays", "every 3 days" or "on Mon, Wed".
  String get frequencyPhrase {
    final label = frequencyLabel(_plan(startDay ?? firstDay, length));
    return frequency == Frequency.weekdays && label != 'every day' ? 'on $label' : label;
  }

  /// "Every day", "Weekdays", "Mon, Wed" for a list row.
  String get frequencyTitle => capitalised(frequencyLabel(_plan(startDay ?? firstDay, length)));

  bool get cadenceChosen => cadence != null && (cadence != Cadence.custom || customDays.isNotEmpty);

  bool get canContinue => switch (step) {
        0 => cadenceChosen,
        2 => length != null,
        3 => startDay != null,
        4 => hasAddress && located,
        _ => true,
      };

  // ---- numbers ----

  Subscription _plan(String start, PlanLength? len) => Subscription(
        id: '',
        customerId: '',
        productId: product.id,
        qty: qty,
        frequency: frequency,
        weekdays: weekdays,
        startDay: start,
        everyDays: everyDays,
        planDays: len?.days ?? 0,
        planDiscountPct: len?.discountPct ?? 0,
      );

  /// Does the plan deliver on its [i]th day (0 = the start day)?
  bool _delivers(Subscription plan, int i) =>
      ScheduleRules.isScheduled(plan, IstTime.dayId(IstTime.addDays(IstTime.parseDay(plan.startDay), i)));

  /// Price and bottle count of a plan length for the current choices.
  PlanQuote quoteFor(PlanLength len) {
    final plan = _plan(startDay ?? firstDay, len);
    final deliveries = [for (var i = 0; i < len.days; i++) if (_delivers(plan, i)) i].length;
    final bottles = deliveries * qty;
    final unit = ScheduleRules.unitPrice(product.price, len.discountPct);
    return PlanQuote(
      deliveries: deliveries,
      bottles: bottles,
      unitPrice: unit,
      total: bottles * unit,
      save: bottles * product.price - bottles * unit,
    );
  }

  PlanQuote? get quote => length == null ? null : quoteFor(length!);

  /// The plan's last delivery day.
  String? get endDay => length == null || startDay == null ? null : _plan(startDay!, length).planEndDay;

  /// Rupees a week, on average.
  int get perWeek => quote == null ? 0 : (quote!.total / length!.days * 7).round();

  /// What the first 7 days cost, after a trial offer if one applies.
  int firstWeekBill(Offer? trial) {
    if (length == null || startDay == null) return 0;
    final plan = _plan(startDay!, length);
    final perDelivery = quote!.unitPrice * qty;
    var bill = 0;
    for (var i = 0; i < 7; i++) {
      if (!_delivers(plan, i)) continue;
      final inTrial = trial != null && i < trial.trialDays;
      bill += perDelivery - (inTrial ? OfferRules.trialDiscount(trial, perDelivery) : 0);
    }
    return bill;
  }

  /// The saving a trial offer gives on this plan, and the deliveries inside it.
  ({int saving, int deliveries}) trialSaving(Offer offer) {
    final plan = _plan(startDay ?? firstDay, length);
    final perDelivery = ScheduleRules.unitPrice(product.price, length?.discountPct ?? 0) * qty;
    final deliveries = [for (var i = 0; i < offer.trialDays; i++) if (_delivers(plan, i)) i].length;
    return (saving: OfferRules.trialDiscount(offer, perDelivery) * deliveries, deliveries: deliveries);
  }

  // ---- the live sentence ----

  List<SentencePart> get sentenceParts => [
        const SentencePart.plain("I'd like "),
        reached >= 1 ? SentencePart.value('$qty ${qty == 1 ? 'bottle' : 'bottles'}', 1) : const SentencePart.empty(1),
        SentencePart.plain(' of ${product.title} '),
        cadenceChosen ? SentencePart.value(frequencyPhrase, 0) : const SentencePart.empty(0),
        const SentencePart.plain(' for '),
        length != null ? SentencePart.value(length!.label, 2) : const SentencePart.empty(2),
        const SentencePart.plain(', starting '),
        startDay != null ? SentencePart.value(prettyDay(startDay!), 3) : const SentencePart.empty(3),
        const SentencePart.plain(', delivered to '),
        reached >= 4 && hasAddress && located ? const SentencePart.value('Home', 4) : const SentencePart.empty(4),
        const SentencePart.plain('.'),
      ];

  /// The sentence as plain text, with "..." where a part is still empty.
  String get sentence => [for (final p in sentenceParts) p.kind == PartKind.empty ? '...' : p.text].join();

  @override
  List<Object?> get props =>
      [product.id, firstDay, address, located, step, reached, forward, fromReview, cadence, customDays, qty, length?.days, startDay];
}
