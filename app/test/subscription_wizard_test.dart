import 'package:flutter_test/flutter_test.dart';
import 'package:worli_dairy/features/consumer/cubit/subscription_wizard_cubit.dart';
import 'package:worli_dairy/features/consumer/cubit/wizard_options.dart';
import 'package:worli_dairy/models/money.dart';
import 'package:worli_dairy/models/product.dart';

const milk = Product(id: 'milk', name: 'Cow Milk', unit: '500 ml', price: 60, category: 'milk');
const trial = Offer(
  id: 'o2',
  name: 'First 7 days at Rs 1',
  description: '',
  type: OfferType.trialPrice,
  trialDays: 7,
  trialDayPrice: 1,
  startDay: '2026-12-01',
  endDay: '2026-12-31',
);

SubscriptionWizardCubit wizard({String address = '12 Hill Road'}) =>
    SubscriptionWizardCubit(product: milk, firstDay: '2026-12-11', address: address);

/// Walks through every step with the choices of the client's screenshots.
SubscriptionWizardCubit filled({Cadence cadence = Cadence.everyDay, int qty = 1, PlanLength? length}) {
  final w = wizard()
    ..pickCadence(cadence)
    ..next()
    ..setQty(qty)
    ..next()
    ..pickLength(length ?? PlanLength.options.first)
    ..next()
    ..pickStart('2026-12-11')
    ..next()
    ..next();
  return w;
}

void main() {
  group('steps', () {
    test('Next needs a choice on the steps that ask for one', () {
      final w = wizard();
      expect(w.state.canContinue, isFalse);
      w.pickCadence(Cadence.custom);
      expect(w.state.canContinue, isFalse); // custom needs at least one day
      w.toggleDay(5);
      w.toggleDay(1);
      expect(w.state.customDays, [1, 5]);
      expect(w.state.canContinue, isTrue);
      w.toggleDay(1);
      expect(w.state.customDays, [5]);
    });

    test('Next does nothing while the step is incomplete', () {
      final w = wizard()..next();
      expect(w.state.step, 0);
    });

    test('an empty address blocks the address step', () {
      final w = wizard(address: '  ')
        ..pickCadence(Cadence.everyDay)
        ..next()
        ..next()
        ..pickLength(PlanLength.options.first)
        ..next()
        ..pickStart('2026-12-11')
        ..next();
      expect(w.state.step, 4);
      expect(w.state.canContinue, isFalse);
      w.setAddress('1 New Street');
      expect(w.state.canContinue, isTrue);
    });

    test('a start day before the first editable day is refused', () {
      final w = wizard()..pickStart('2026-12-10');
      expect(w.state.startDay, isNull);
      w.pickStart('2026-12-11');
      expect(w.state.startDay, '2026-12-11');
    });

    test('quantity stays between 1 and the maximum', () {
      final w = wizard()..setQty(0);
      expect(w.state.qty, 1);
      w.setQty(99);
      expect(w.state.qty, 10);
    });

    test('a step opened from the review returns straight to it', () {
      final w = filled()..edit(2);
      expect(w.state.step, 2);
      expect(w.state.forward, isFalse);
      w.pickLength(PlanLength.options.last);
      w.next();
      expect(w.state.step, 5);
      expect(w.state.quote!.unitPrice, 48);
    });

    test('Back goes one step, or to the review when opened from it', () {
      final w = filled();
      w.back();
      expect(w.state.step, 4);
      w.edit(0);
      w.back();
      expect(w.state.step, 5);
    });

    test('when the cutoff moves the first day, a stale start date is cleared', () {
      final w = filled()..syncFirstDay('2026-12-12');
      expect(w.state.startDay, isNull);
      expect(w.state.step, 3);
      final other = wizard()..pickStart('2026-12-20');
      other.syncFirstDay('2026-12-12');
      expect(other.state.startDay, '2026-12-20');
    });
  });

  group('derived values', () {
    test('1 bottle every day for a month: 28 bottles, Rs 54 each, Rs 1,512', () {
      final s = filled().state;
      final q = s.quote!;
      expect([q.deliveries, q.bottles, q.unitPrice, q.total, q.save], [28, 28, 54, 1512, 168]);
      expect(s.endDay, '2027-01-07');
      expect(s.perWeek, 378);
    });

    test('3 and 6 month plans', () {
      final three = filled(length: PlanLength.options[1]).state.quote!;
      expect([three.unitPrice, three.total, three.save], [51, 4284, 756]);
      final six = filled(length: PlanLength.options[2]).state;
      expect([six.quote!.unitPrice, six.quote!.total, six.quote!.save], [48, 8064, 2016]);
      expect(six.endDay, '2027-05-27');
    });

    test('two bottles each time doubles the bottles and the total', () {
      final q = filled(qty: 2).state.quote!;
      expect([q.deliveries, q.bottles, q.total], [28, 56, 3024]);
    });

    test('deliveries depend on how often', () {
      int deliveries(Cadence c) => filled(cadence: c).state.quote!.deliveries;
      expect(deliveries(Cadence.weekdays), 20);
      expect(deliveries(Cadence.weekends), 8);
      expect(deliveries(Cadence.every2), 14);
      expect(deliveries(Cadence.every3), 10);
      expect(deliveries(Cadence.every4), 7);
    });

    test('every length shows its own quote before one is picked', () {
      final w = wizard()..pickCadence(Cadence.everyDay);
      expect(w.state.quoteFor(PlanLength.options[1]).total, 4284);
      expect(w.state.quote, isNull);
    });

    test('first week bill, with and without the trial offer', () {
      final s = filled().state;
      expect(s.firstWeekBill(null), 7 * 54);
      expect(s.firstWeekBill(trial), 7);
      expect(s.trialSaving(trial), (saving: 53 * 7, deliveries: 7));
    });

    test('the trial counts only the deliveries inside its days', () {
      final s = filled(cadence: Cadence.every3).state;
      expect(s.trialSaving(trial).deliveries, 3); // days 1, 4 and 7
    });
  });

  group('sentence', () {
    test('empty parts show as dots, the current step is marked', () {
      final w = wizard();
      expect(w.state.sentence, "I'd like ... of Cow Milk 500 ml ... for ..., starting ..., delivered to ....");
      expect(w.state.sentenceParts.where((p) => p.kind == PartKind.empty).length, 5);
    });

    test('it fills in as choices are made', () {
      final w = wizard()
        ..pickCadence(Cadence.weekends)
        ..next();
      expect(w.state.sentence, "I'd like 1 bottle of Cow Milk 500 ml on weekends for ..., starting ..., delivered to ....");
      w.setQty(2);
      expect(w.state.sentence, contains('2 bottles'));
    });

    test('the full sentence of the review', () {
      expect(filled().state.sentence, "I'd like 1 bottle of Cow Milk 500 ml every day for 1 month, starting Fri, 11 Dec, delivered to Home.");
      expect(filled(cadence: Cadence.every3).state.sentence, contains('every 3 days'));
    });

    test('custom days are named', () {
      final w = wizard()
        ..pickCadence(Cadence.custom)
        ..toggleDay(1)
        ..toggleDay(3);
      expect(w.state.frequencyPhrase, 'on Mon, Wed');
      expect(w.state.frequencyTitle, 'Mon, Wed');
    });
  });
}
