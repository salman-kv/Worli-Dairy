import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/brand.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';
import '../../../repositories/catalog_repository.dart';
import '../cubit/products_cubit.dart';
import 'admin_loading.dart';
import 'admin_widgets.dart';
import 'form_checks.dart';

const _categories = ['milk', 'curd', 'paneer', 'ghee', 'butter'];

/// Product list with add, edit and an active switch.
class ProductsPage extends StatelessWidget {
  const ProductsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => ProductsCubit(c.read<CatalogRepository>()),
        child: BlocBuilder<ProductsCubit, ProductsState>(
          builder: (context, s) {
            if (s.loading) return const LoadingView();
            if (s.error != null) return ErrorView(s.error!);
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SectionHeader(
                  title: 'Products',
                  subtitle: 'Inactive products disappear from the shop but old orders keep working.',
                  action: FilledButton.icon(
                    style: compactFilled,
                    onPressed: () => _edit(context, null),
                    icon: const Icon(Icons.add),
                    label: const Text('Add product'),
                  ),
                ),
                if (s.products.isEmpty)
                  const EmptyState(
                    icon: Icons.local_drink_outlined,
                    text: 'No products yet.',
                    hint: 'Tap "Add product" to create the first one.',
                  )
                else
                  for (var i = 0; i < s.products.length; i++)
                    Staggered(
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ProductTile(s.products[i], onEdit: () => _edit(context, s.products[i])),
                      ),
                    ),
              ],
            );
          },
        ),
      );

  Future<void> _edit(BuildContext context, Product? existing) async {
    final cubit = context.read<ProductsCubit>();
    final result = await showDialog<Product>(context: context, builder: (_) => _ProductDialog(existing));
    if (result == null || !context.mounted) return;
    await guarded(context, () => cubit.save(result), success: existing == null ? 'Product added' : 'Product saved');
  }
}

class _ProductTile extends StatelessWidget {
  final Product p;
  final VoidCallback onEdit;
  const _ProductTile(this.p, {required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        onTap: onEdit,
        hoverColor: hoverTint,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        leading: Opacity(
          opacity: p.active ? 1 : 0.5,
          child: SizedBox(width: 56, height: 56, child: ProductPhoto(product: p, height: 56, radius: 12)),
        ),
        title: Text(p.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: p.active ? AppColors.ink : AppColors.muted)),
        subtitle: Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(rupees(p.price), style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.rust)),
            Text(p.category, style: const TextStyle(color: AppColors.muted)),
            if (!p.active) const Pill.off('inactive'),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: p.active,
              onChanged: (v) => guarded(
                context,
                () => context.read<ProductsCubit>().setActive(p, v),
                success: v ? '${p.title} is active' : '${p.title} is inactive',
              ),
            ),
            IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_outlined), tooltip: 'Edit'),
          ],
        ),
      ),
    );
  }
}

/// Add or edit form. Returns the product, or null if cancelled.
class _ProductDialog extends StatefulWidget {
  final Product? existing;
  const _ProductDialog(this.existing);

  @override
  State<_ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<_ProductDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _unit = TextEditingController(text: widget.existing?.unit ?? '');
  late final _price = TextEditingController(text: widget.existing?.price.toString() ?? '');
  late String _category = _categories.contains(widget.existing?.category) ? widget.existing!.category : 'milk';
  late bool _active = widget.existing?.active ?? true;
  late final _description = TextEditingController(text: widget.existing?.description ?? '');
  late final _tags = TextEditingController(text: widget.existing?.tags.join(', ') ?? '');
  late final _nutrition = TextEditingController(text: widget.existing?.nutrition ?? '');

  @override
  void dispose() {
    _name.dispose();
    _unit.dispose();
    _price.dispose();
    _description.dispose();
    _tags.dispose();
    _nutrition.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final tags = [for (final t in _tags.text.split(',')) if (t.trim().isNotEmpty) t.trim()];
    // Keeps the delivery text and images already saved on an existing product.
    final base = widget.existing;
    Navigator.pop(
      context,
      Product(
        id: base?.id ?? '',
        name: _name.text.trim(),
        unit: _unit.text.trim(),
        price: int.parse(_price.text.trim()),
        category: _category,
        active: _active,
        description: _description.text.trim(),
        tags: tags,
        nutrition: _nutrition.text.trim(),
        deliveryInfo: base?.deliveryInfo ?? '',
        images: base?.images ?? const [],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String? required(String? v) => FormChecks.name(v, max: 40);
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add product' : 'Edit product'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Name (e.g. Cow Milk)'), validator: required),
                const SizedBox(height: 12),
                TextFormField(controller: _unit, decoration: const InputDecoration(labelText: 'Unit (e.g. 500 ml)'), validator: required),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Price in rupees', prefixText: '₹ '),
                  validator: FormChecks.wholeNumber,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [for (final c in _categories) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  minLines: 2,
                  maxLines: 5,
                  maxLength: 400,
                  decoration: const InputDecoration(labelText: 'Description (optional)'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _tags,
                  decoration: const InputDecoration(labelText: 'Tags, comma separated', hintText: 'Single Origin, Non Pasteurised'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nutrition,
                  minLines: 3,
                  maxLines: 8,
                  decoration: const InputDecoration(labelText: 'Nutrition (one per line)', hintText: 'Energy: 62 kcal\nProtein: 3.2 g'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  subtitle: const Text('Customers can order it'),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(style: compactFilled, onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
