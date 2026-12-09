import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/product.dart';
import 'wizard_options.dart';
import 'wizard_state.dart';

/// The six steps of "New subscription". It only holds the customer's choices;
/// saving the subscription is left to the page, which calls PlansCubit.
class SubscriptionWizardCubit extends Cubit<WizardState> {
  SubscriptionWizardCubit({required Product product, required String firstDay, required String address, bool located = true})
      : super(WizardState(product: product, firstDay: firstDay, address: address, located: located));

  void pickCadence(Cadence c) => emit(state.copyWith(cadence: c));

  void toggleDay(int day) {
    final days = [...state.customDays];
    if (!days.remove(day)) days.add(day);
    emit(state.copyWith(customDays: days..sort()));
  }

  void setQty(int qty) => emit(state.copyWith(qty: qty.clamp(1, WizardState.maxQty)));

  void pickLength(PlanLength length) => emit(state.copyWith(length: length));

  void pickStart(String day) {
    if (day.compareTo(state.firstDay) >= 0) emit(state.copyWith(startDay: day));
  }

  void setAddress(String address, {bool located = true}) => emit(state.copyWith(address: address, located: located));

  /// The order cutoff moved the first startable day. A start date that is no
  /// longer allowed is cleared and the customer picks again.
  void syncFirstDay(String firstDay) {
    if (firstDay == state.firstDay) return;
    final stale = state.startDay != null && state.startDay!.compareTo(firstDay) < 0;
    emit(state.copyWith(
      firstDay: firstDay,
      startDay: stale ? null : state.startDay,
      step: stale && state.step > 3 ? 3 : state.step,
      fromReview: false,
    ));
  }

  void next() {
    if (!state.canContinue || state.step >= WizardState.lastStep) return;
    _go(state.fromReview ? WizardState.lastStep : state.step + 1, forward: true);
  }

  /// One step back, or straight to the review when the step was opened from it.
  void back() {
    if (state.fromReview) return _go(WizardState.lastStep, forward: false);
    if (state.step > 0) _go(state.step - 1, forward: false);
  }

  /// Opens an earlier step from the review; Next comes straight back.
  void edit(int step) {
    _go(step, forward: false, fromReview: true);
  }

  void _go(int step, {required bool forward, bool fromReview = false}) {
    final reached = step > state.reached ? step : state.reached;
    emit(state.copyWith(step: step, reached: reached, forward: forward, fromReview: fromReview));
  }
}
