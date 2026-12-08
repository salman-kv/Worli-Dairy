import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../cubit/plans_cubit.dart';
import 'skeleton.dart';
import 'product_grid.dart';

/// Shop tab ("All products"): every product, to subscribe to or add once.
class ShopPage extends StatelessWidget {
  const ShopPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlansCubit, PlansState>(
      builder: (context, state) {
        final loaded = !state.loading && state.error == null;
        return Scaffold(
          appBar: titleBar('All products'),
          body: loaded
              ? ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [ProductGrid(state: state)])
              : SkeletonOrError(loading: state.loading, error: state.error),
        );
      },
    );
  }
}
