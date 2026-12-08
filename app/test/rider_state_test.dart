import 'package:flutter_test/flutter_test.dart';
import 'package:worli_dairy/core/ist_time.dart';
import 'package:worli_dairy/features/rider/cubit/rider_state.dart';
import 'package:worli_dairy/models/delivery.dart';

Stop _stop(String phone, {Delivery? record}) => Stop(
      day: '2026-12-09',
      customerId: phone,
      customerName: 'C$phone',
      address: 'Worli',
      instructions: '',
      routeSeq: 1,
      balance: 100,
      lines: const [OrderLine(productId: 'p', name: 'Cow Milk 500 ml', qty: 1, price: 60)],
      record: record,
    );

void main() {
  // 6:30 AM IST on 9 Dec 2026 is 01:00 UTC.
  final before = DateTime.utc(2026, 12, 9, 1, 0);
  final after = DateTime.utc(2026, 12, 9, 2, 0); // 7:30 AM IST

  RiderState make(DateTime now, List<Stop> stops) =>
      RiderState(day: IstTime.todayId(now), tomorrow: IstTime.tomorrowId(now), now: now, stops: stops);

  test('before lockout open stops are pending and the window is open', () {
    final s = make(before, [_stop('1')]);
    expect(s.windowOpen, isTrue);
    expect(s.pendingCount, 1);
    expect(s.windowText, contains('30 min left'));
  });

  test('after lockout open stops count as not delivered', () {
    final s = make(after, [_stop('1')]);
    expect(s.windowOpen, isFalse);
    expect(s.pendingCount, 0);
    expect(s.notDeliveredCount, 1);
    expect(s.windowText, 'Window closed');
  });

  test('tomorrow is editable before the cutoff, locked after', () {
    expect(make(before, []).tomorrowEditable, isTrue);
    expect(make(DateTime.utc(2026, 12, 9, 15, 0), []).tomorrowEditable, isFalse); // 8:30 PM IST
  });
}
