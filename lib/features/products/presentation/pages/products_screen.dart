import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../inventory/presentation/widgets/material_photo.dart';
import '../../domain/entities/product_summary.dart';
import '../providers/product_providers.dart';
import 'product_details_screen.dart';

class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({this.readyOnly = false, super.key});
  final bool readyOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final rose = dark ? const Color(0xFFFFB4C4) : const Color(0xFF8F4B5C);
    final blush = dark ? const Color(0xFF38272F) : const Color(0xFFFBE8E5);
    final products = ref.watch(productsProvider).whenData((items) => readyOnly
        ? items.where((product) => product.readyStock > 0).toList()
        : items);
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF20191D) : const Color(0xFFFFF9F3),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        backgroundColor: Colors.transparent,
        title: Text('HayThi Studio',
            style: TextStyle(color: rose, fontWeight: FontWeight.w600)),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                BackButton(
                    color: rose,
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/more');
                      }
                    }),
                Expanded(
                    child: Text(readyOnly ? 'Ready to sell' : 'Products',
                        style: theme.textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w700))),
              ]),
              const SizedBox(height: 12),
              Expanded(
                child: products.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                      child: TextButton(
                    onPressed: () => ref.invalidate(productsProvider),
                    child: const Text('Could not load products. Retry'),
                  )),
                  data: (items) => items.isEmpty
                      ? const Center(child: Text('No products yet'))
                      : ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) => _ProductCard(
                              product: items[index], rose: rose, blush: blush),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: const Color(0xFF8F4B5C),
                  foregroundColor: Colors.white,
                ),
                onPressed: () => context.push('/products/new'),
                icon: const Icon(Icons.add),
                label: const Text('Add Product'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard(
      {required this.product, required this.rose, required this.blush});

  final ProductSummary product;
  final Color rose;
  final Color blush;

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    final price =
        '${MaterialLocalizations.of(context).formatDecimal(product.sellingPrice)} MMK';
    final stock = '${product.readyStock} ready to sell';
    return Card(
      margin: EdgeInsets.zero,
      color: blush,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => ProductDetailsScreen(productId: product.id),
        )),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            MaterialPhoto(path: product.imagePath, size: 88),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(product.name,
                      style: typography.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  Text(product.category, style: typography.bodySmall),
                  const SizedBox(height: 4),
                  Text(price,
                      style: typography.titleSmall
                          ?.copyWith(color: rose, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(stock, style: typography.bodySmall),
                ])),
            Icon(Icons.chevron_right, color: rose),
          ]),
        ),
      ),
    );
  }
}
