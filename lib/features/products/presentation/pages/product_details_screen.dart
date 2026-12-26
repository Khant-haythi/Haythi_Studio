import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../inventory/presentation/widgets/material_photo.dart';
import '../providers/product_providers.dart';

class ProductDetailsScreen extends ConsumerStatefulWidget {
  const ProductDetailsScreen({required this.productId, super.key});
  final String productId;
  @override
  ConsumerState<ProductDetailsScreen> createState() => _ProductDetailsState();
}

class _ProductDetailsState extends ConsumerState<ProductDetailsScreen> {
  int _quantity = 1;
  bool _saving = false;

  Future<void> _addStock() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(addProductStockProvider)(widget.productId, _quantity);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Added $_quantity finished items to stock.')));
        setState(() => _quantity = 1);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not add stock. Please try again.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final rose = dark ? const Color(0xFFFFB4C4) : const Color(0xFF8F4B5C);
    return PopScope(
        canPop: !_saving,
        child: Scaffold(
          appBar: AppBar(title: const Text('Product Details')),
          body: ref.watch(productsProvider).when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                    child: TextButton(
                        onPressed: () => ref.invalidate(productsProvider),
                        child: const Text('Could not load product. Retry'))),
                data: (products) {
                  final matches =
                      products.where((item) => item.id == widget.productId);
                  if (matches.isEmpty)
                    return const Center(
                        child: Text('Product is no longer available.'));
                  final product = matches.first;
                  return SafeArea(
                      child: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                        LayoutBuilder(
                            builder: (context, constraints) => Center(
                                child: MaterialPhoto(
                                    path: product.imagePath,
                                    size: constraints.maxWidth
                                        .clamp(0, 480)
                                        .toDouble()))),
                        const SizedBox(height: 24),
                        Text(product.category,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(color: rose)),
                        const SizedBox(height: 6),
                        Text(product.name,
                            style: theme.textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        Text(
                            '${MaterialLocalizations.of(context).formatDecimal(product.sellingPrice)} MMK',
                            style: theme.textTheme.headlineSmall?.copyWith(
                                color: rose, fontWeight: FontWeight.w700)),
                        if (product.description?.isNotEmpty ?? false) ...[
                          const SizedBox(height: 16),
                          Text(product.description!),
                        ],
                        const SizedBox(height: 28),
                        Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                                color: dark
                                    ? const Color(0xFF38272F)
                                    : const Color(0xFFFBE7ED),
                                borderRadius: BorderRadius.circular(22)),
                            child: Column(children: [
                              Row(children: [
                                Icon(Icons.inventory_2_outlined, color: rose),
                                const SizedBox(width: 12),
                                const Expanded(child: Text('In stock')),
                                Text('${product.readyStock} items',
                                    style: theme.textTheme.titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w700))
                              ]),
                              const Divider(height: 30),
                              const Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text('Quantity to add')),
                              const SizedBox(height: 8),
                              Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                        tooltip: 'Decrease quantity',
                                        onPressed: _saving || _quantity <= 1
                                            ? null
                                            : () => setState(() => _quantity--),
                                        icon: const Icon(Icons.remove)),
                                    Text('$_quantity',
                                        style: theme.textTheme.titleLarge),
                                    IconButton(
                                        tooltip: 'Increase quantity',
                                        onPressed: _saving ||
                                                _quantity >= 1000000
                                            ? null
                                            : () => setState(() => _quantity++),
                                        icon: const Icon(Icons.add)),
                                  ]),
                            ])),
                        const SizedBox(height: 12),
                        Text(
                            'Record finished items you already have. For earrings, count pairs. Material quantities are not deducted.',
                            style: theme.textTheme.bodySmall),
                        const SizedBox(height: 28),
                        FilledButton.icon(
                            style: FilledButton.styleFrom(
                                backgroundColor: rose,
                                foregroundColor: dark
                                    ? const Color(0xFF301A23)
                                    : Colors.white,
                                minimumSize: const Size.fromHeight(54)),
                            onPressed: _saving ? null : _addStock,
                            icon: const Icon(Icons.add),
                            label: Text(_saving ? 'Saving...' : 'Add Stock')),
                      ]));
                },
              ),
        ));
  }
}
