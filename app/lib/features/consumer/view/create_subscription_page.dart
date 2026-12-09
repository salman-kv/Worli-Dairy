import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../models/product.dart';
import '../cubit/plans_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/subscription_wizard_cubit.dart';
import '../cubit/wallet_cubit.dart';
import '../cubit/wizard_state.dart';
import '../cutoff_text.dart';
import 'common.dart';
import 'subscription_wizard/address_step.dart';
import 'subscription_wizard/frequency_step.dart';
import 'subscription_wizard/length_step.dart';
import 'subscription_wizard/quantity_step.dart';
import 'subscription_wizard/review_step.dart';
import 'subscription_wizard/start_step.dart';
import 'subscription_wizard/wizard_bottom_bar.dart';
import 'subscription_wizard/wizard_header.dart';

/// "New subscription": a six-step wizard (how often, bottles, how long, start
/// date, address, review) with a sentence that fills in as the customer picks.
/// A live trial offer and its saving show on the review, BEFORE confirming.
class CreateSubscriptionPage extends StatelessWidget {
  /// The product to subscribe to. Without one the first milk product is used.
  final Product? product;
  const CreateSubscriptionPage({super.key, this.product});

  /// Opens the page. The cubits are passed along because pushed pages sit
  /// outside the shell's widget tree.
  static void open(BuildContext context, {Product? product}) {
    final plans = context.read<PlansCubit>();
    final profile = context.read<ProfileCubit>();
    final wallet = context.read<WalletCubit>();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => MultiBlocProvider(
        providers: [BlocProvider.value(value: plans), BlocProvider.value(value: profile), BlocProvider.value(value: wallet)],
        child: CreateSubscriptionPage(product: product),
      ),
    ));
  }

  /// A daily subscription to ghee makes little sense, so default to milk.
  Product? _chosen(PlansState state) {
    if (product != null) return product;
    final products = state.activeProducts;
    final milk = products.where((p) => p.category == 'milk');
    return milk.isNotEmpty ? milk.first : products.firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final plans = context.watch<PlansCubit>().state;
    final chosen = _chosen(plans);
    if (chosen == null) {
      return Scaffold(
        appBar: titleBar('New subscription', back: true),
        body: LoadingOrError(loading: plans.loading, error: 'No products are available right now.'),
      );
    }
    return BlocProvider(
      create: (_) => SubscriptionWizardCubit(
        product: chosen,
        firstDay: firstEditableId(plans.now, plans.settings),
        address: plans.profile?.address ?? '',
        located: plans.profile?.hasLocation ?? false,
      ),
      child: const _WizardView(),
    );
  }
}

class _WizardView extends StatefulWidget {
  const _WizardView();

  @override
  State<_WizardView> createState() => _WizardViewState();
}

class _WizardViewState extends State<_WizardView> {
  bool _busy = false;

  Future<void> _subscribe(WizardState s) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final plans = context.read<PlansCubit>();
    setState(() => _busy = true);
    final error = await plans.create(
      product: s.product,
      qty: s.qty,
      frequency: s.frequency,
      weekdays: s.weekdays,
      startDay: s.startDay!,
      everyDays: s.everyDays,
      planDays: s.length!.days,
      planDiscountPct: s.length!.discountPct,
      endDay: s.endDay,
      trialOffer: plans.state.trialOffer,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _busy = false);
      showMsg(context, error);
      return;
    }
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text('Subscription started. First delivery: ${prettyDay(s.startDay!)}.')));
  }

  Widget _step(WizardState s) => switch (s.step) {
        0 => FrequencyStep(state: s),
        1 => QuantityStep(state: s),
        2 => LengthStep(state: s),
        3 => StartStep(state: s),
        4 => AddressStep(state: s),
        _ => ReviewStep(state: s),
      };

  /// Slides the new step in from the side it is coming from while the old one
  /// slides out the other way.
  Widget _slide(Widget child, Animation<double> animation, WizardState s) {
    final entering = child.key == ValueKey(s.step);
    final dx = (entering ? 0.12 : -0.12) * (s.forward ? 1 : -1);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(position: Tween(begin: Offset(dx, 0), end: Offset.zero).animate(animation), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SubscriptionWizardCubit>().state;
    final wizard = context.read<SubscriptionWizardCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<PlansCubit, PlansState>(
          listenWhen: (a, b) => a.profile?.address != b.profile?.address || a.profile?.hasLocation != b.profile?.hasLocation,
          listener: (_, plans) => wizard.setAddress(plans.profile?.address ?? '', located: plans.profile?.hasLocation ?? false),
        ),
        BlocListener<PlansCubit, PlansState>(listener: (_, plans) => wizard.syncFirstDay(firstEditableId(plans.now, plans.settings))),
      ],
      child: PopScope(
        canPop: s.step == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) wizard.back();
        },
        child: Scaffold(
          appBar: titleBar('New subscription', back: true),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  WizardHeader(step: s.step, reached: s.reached),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) => _slide(child, animation, s),
                      layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
                      child: KeyedSubtree(key: ValueKey(s.step), child: _step(s)),
                    ),
                  ),
                  WizardBottomBar(state: s, busy: _busy, onSubscribe: () => _subscribe(s)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
