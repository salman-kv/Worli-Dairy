import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worli_dairy/core/ist_time.dart';
import 'package:worli_dairy/core/theme.dart';
import 'package:worli_dairy/features/rider/cubit/rider_state.dart';
import 'package:worli_dairy/features/rider/view/done_section.dart';
import 'package:worli_dairy/features/rider/view/route_cards.dart';
import 'package:worli_dairy/features/rider/view/stop_card.dart';
import 'package:worli_dairy/models/delivery.dart';

Stop _stop(String phone, {String instructions = '', Delivery? record}) => Stop(
      day: '2026-12-09',
      customerId: phone,
      customerName: 'Customer $phone',
      address: 'Flat 1, Worli, Mumbai',
      instructions: instructions,
      routeSeq: 1,
      balance: 100,
      lines: const [OrderLine(productId: 'p', name: 'Cow Milk 500 ml', qty: 2, price: 60)],
      record: record,
    );

Widget _wrap(Widget child) => MaterialApp(theme: AppTheme.light(), home: Scaffold(body: SingleChildScrollView(child: child)));

void main() {
  final before = DateTime.utc(2026, 12, 9, 1, 0); // 6:30 AM IST
  final after = DateTime.utc(2026, 12, 9, 2, 0); // 7:30 AM IST

  RiderState make(DateTime now, List<Stop> stops) =>
      RiderState(day: IstTime.todayId(now), tomorrow: IstTime.tomorrowId(now), now: now, stops: stops);

  testWidgets('an open stop shows the customer, items, instructions and the three actions', (tester) async {
    var delivered = 0, notDelivered = 0, called = 0;
    await tester.pumpWidget(_wrap(StopCard(
      number: 3,
      stop: _stop('9000000001', instructions: 'Leave at the door'),
      isNext: true,
      onDelivered: () => delivered++,
      onNotDelivered: () => notDelivered++,
      onCall: () => called++,
      onNavigate: () {},
    )));
    expect(find.text('Customer 9000000001'), findsOneWidget);
    expect(find.text('2 x Cow Milk 500 ml'), findsOneWidget);
    expect(find.text('Leave at the door'), findsOneWidget);
    expect(find.text('Next stop'), findsOneWidget);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('Navigate'), findsOneWidget);

    await tester.tap(find.text('Delivered'));
    await tester.tap(find.text('Call'));
    await tester.tap(find.text('Not delivered'));
    expect([delivered, called, notDelivered], [1, 1, 1]);
  });

  testWidgets('a saving stop cannot be delivered or declined twice', (tester) async {
    var delivered = 0;
    await tester.pumpWidget(_wrap(StopCard(number: 1, stop: _stop('1'), saving: true, onDelivered: () => delivered++, onNotDelivered: () => delivered++)));
    await tester.tap(find.text('Not delivered'), warnIfMissed: false);
    expect(delivered, 0);
  });

  testWidgets("tomorrow's preview has no buttons", (tester) async {
    await tester.pumpWidget(_wrap(StopCard(number: 1, stop: _stop('1'), readOnly: true)));
    expect(find.text('Delivered'), findsNothing);
    expect(find.text('Not delivered'), findsNothing);
  });

  testWidgets('the progress card shows delivered of total and the clock', (tester) async {
    final done = Delivery(
      id: 'd',
      day: '2026-12-09',
      customerId: '2',
      riderId: 'r',
      status: DeliveryStatus.delivered,
      amount: 120,
      clientAt: before,
    );
    await tester.pumpWidget(_wrap(ProgressCard(state: make(before, [_stop('1'), _stop('2', record: done)]))));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('of 2 stops delivered'), findsOneWidget);
    expect(find.text('1 pending'), findsOneWidget);
    expect(find.textContaining('left'), findsOneWidget);
  });

  testWidgets('after the lockout the card says Closed and open stops count as missed', (tester) async {
    await tester.pumpWidget(_wrap(ProgressCard(state: make(after, [_stop('1'), _stop('2')]))));
    await tester.pumpAndSettle();
    expect(find.text('2 not delivered'), findsOneWidget);
    expect(find.textContaining('Closed at'), findsOneWidget);
  });

  testWidgets('a missed stop can be given a real reason', (tester) async {
    Stop? picked;
    await tester.pumpWidget(_wrap(MissedSection(stops: [_stop('5')], onAddReason: (s) => picked = s)));
    expect(find.textContaining('1 missed'), findsOneWidget);
    await tester.tap(find.text('Add reason'));
    expect(picked?.customerId, '5');
  });
}
