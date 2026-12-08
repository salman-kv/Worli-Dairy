import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../core/motion.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';
import '../cubit/plans_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/wallet_cubit.dart';
import '../cutoff_text.dart';
import 'common.dart';
import 'create_subscription_page.dart';
import 'product_action_bar.dart';
import 'product_features.dart';
import 'product_gallery.dart';
import 'product_info_parts.dart';

/// Everything about one product: pictures, price, what it is, nutrition and
/// delivery, with "Add once" and "Subscribe" pinned at the bottom.
class ProductDetailPage extends StatefulWidget {
  final Product product;
  const ProductDetailPage({super.key, required this.product});

  /// The cubits are passed along because pushed pages sit outside the shell's
  /// widget tree (the subscribe wizard opened from here needs all three).
  static void open(BuildContext context, {required Product product}) {
    final plans = context.read<PlansCubit>();
    final profile = context.read<ProfileCubit>();
    final wallet = context.read<WalletCubit>();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => MultiBlocProvider(
        providers: [BlocProvider.value(value: plans), BlocProvider.value(value: profile), BlocProvider.value(value: wallet)],
        child: ProductDetailPage(product: product),
      ),
    ));
  }

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  bool _busy = false;

  /// One-time add-on for the first day still editable, with the cutoff message.
  Future<void> _addOnce() async {
    final cubit = context.read<PlansCubit>();
    final state = cubit.state;
    final now = DateTime.now();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final error = await cubit.addOn(widget.product, 1);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error == null) navigator.pop();
    final day = prettyDay(firstEditableId(now, state.settings));
    messenger.showSnackBar(SnackBar(content: Text(error ?? 'Added 1 x ${widget.product.title} for $day. ${cutoffMessage(now, state.settings)}')));
  }

  Future<void> _share() async {
    final p = widget.product;
    final tags = p.tags.isEmpty ? '' : ' ${p.tags.join(', ')}.';
    await Clipboard.setData(ClipboardData(text: '${p.title} for ${rupees(p.price)} from Worli Dairy.$tags'));
    if (mounted) showMsg(context, 'Product details copied');
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final state = context.watch<PlansCubit>().state;
    return Scaffold(
      appBar: titleBar(
        '',
        back: true,
        actions: [
          TextButton.icon(onPressed: _share, icon: const Icon(Icons.share_outlined), label: const Text('Share')),
          const SizedBox(width: 8),
        ],
      ),
      bottomNavigationBar: ProductActionBar(state: state, busy: _busy, onAddOnce: _addOnce, onSubscribe: () => CreateSubscriptionPage.open(context, product: p)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          FadeSlideIn(child: ProductGallery(product: p)),
          const SizedBox(height: 16),
          FadeSlideIn(delay: const Duration(milliseconds: 100), child: _SummaryCard(product: p)),
          if (p.nutritionRows.isNotEmpty) ...[
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 200),
              child: InfoTile(title: 'Nutrition per ${_basis(p.unit)}', child: NutritionTable(product: p)),
            ),
          ],
          if (p.deliveryInfo.isNotEmpty) ...[
            const SizedBox(height: 12),
            FadeSlideIn(
              delay: const Duration(milliseconds: 280),
              child: InfoTile(
                title: 'Delivery information',
                child: Text(p.deliveryInfo, style: const TextStyle(fontSize: 16, height: 1.45, color: AppColors.muted)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Nutrition is listed per 100 g for solids and per 100 ml for liquids.
  String _basis(String unit) => unit.toLowerCase().replaceAll('ml', '').contains('g') ? '100 g' : '100 ml';
}

/// Name, price, unit, tags, description and the four feature icons.
class _SummaryCard extends StatelessWidget {
  final Product product;
  const _SummaryCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final p = product;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(p.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, height: 1.2, color: AppColors.ink))),
                const SizedBox(width: 12),
                Text(rupees(p.price), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.rust)),
              ],
            ),
            const SizedBox(height: 2),
            Text(p.unit, style: const TextStyle(fontSize: 16, color: AppColors.muted)),
            if (p.tags.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final t in p.tags) TagPill(t)]),
            ],
            if (p.description.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(p.description, style: const TextStyle(fontSize: 16, height: 1.5, color: AppColors.ink)),
            ],
            const SizedBox(height: 20),
            FeatureRow(features: featuresFor(p)),
          ],
        ),
      ),
    );
  }
}
