import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router.dart';
import '../../../../core/theme/theme_mode_provider.dart';
import '../../../inventory/domain/entities/material_entity.dart';
import '../../../inventory/presentation/providers/inventory_providers.dart';
import '../../../inventory/presentation/widgets/material_photo.dart';
import '../../../products/presentation/pages/products_screen.dart';
import '../providers/dashboard_providers.dart';

String _quantity(double value) => value == value.truncateToDouble()
    ? value.toStringAsFixed(0)
    : value.toString();

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final rose = dark ? const Color(0xFFFFB4C4) : const Color(0xFF8F4B5C);
    final blush = dark ? const Color(0xFF38272F) : const Color(0xFFFBE7ED);
    final materials = ref.watch(materialsProvider);
    final products = ref.watch(studioProductTotalsProvider);
    final alerts = (materials.asData?.value ?? [])
        .where((item) => item.isLowStock || item.isOutOfStock)
        .toList()
      ..sort((a, b) {
        if (a.isOutOfStock != b.isOutOfStock) return a.isOutOfStock ? -1 : 1;
        return a.quantityOnHand.compareTo(b.quantityOnHand);
      });
    final units = {
      for (final unit in ref.watch(unitsProvider).asData?.value ?? [])
        unit.id: unit.symbol
    };
    void showAlerts() => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const _StockAlertsScreen()));
    final date =
        MaterialLocalizations.of(context).formatMediumDate(DateTime.now());
    final month =
        MaterialLocalizations.of(context).formatMonthYear(DateTime.now());
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF20191D) : const Color(0xFFFFF9F5),
      body: SafeArea(
          bottom: false,
          child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              children: [
                Row(children: [
                  Image.asset(
                    'assets/branding/haythi-studio-symbol.png',
                    color: rose,
                    colorBlendMode: BlendMode.srcIn,
                    width: 48,
                    height: 48,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(
                    'HayThi Studio',
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(color: rose, fontWeight: FontWeight.w700),
                  )),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Overview',
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(date, style: theme.textTheme.bodyMedium),
                    ],
                  )),
                  IconButton(
                    tooltip: 'Stock notifications',
                    onPressed: showAlerts,
                    icon: Badge(
                      isLabelVisible: alerts.isNotEmpty,
                      label: Text('${alerts.length}'),
                      child: const Icon(Icons.notifications_none_rounded),
                    ),
                  ),
                  IconButton(
                    tooltip:
                        dark ? 'Switch to light mode' : 'Switch to dark mode',
                    onPressed: () async {
                      try {
                        await ref.read(themeModeProvider.notifier).select(
                              dark ? ThemeMode.light : ThemeMode.dark,
                            );
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Could not save appearance. Please try again.')),
                          );
                        }
                      }
                    },
                    icon: Icon(dark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined),
                  ),
                ]),
                const SizedBox(height: 24),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _SummaryCard(
                      label: 'Materials',
                      count: materials.asData?.value.length,
                      icon: Icons.layers_outlined,
                      color: blush,
                      accent: rose,
                      onTap: () => context.go(AppRoutes.inventory)),
                  const SizedBox(width: 8),
                  _SummaryCard(
                      label: 'Products',
                      count: products.asData?.value.products,
                      icon: Icons.shopping_bag_outlined,
                      color: blush,
                      accent: rose,
                      onTap: () => context.push(AppRoutes.products)),
                  const SizedBox(width: 8),
                  _SummaryCard(
                      label: 'Ready to sell',
                      count: products.asData?.value.readyStock,
                      icon: Icons.sell_outlined,
                      color: blush,
                      accent: rose,
                      onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                              builder: (_) =>
                                  const ProductsScreen(readyOnly: true)))),
                ]),
                if (products.hasError)
                  TextButton(
                      onPressed: () =>
                          ref.invalidate(studioProductTotalsProvider),
                      child: const Text('Retry product totals')),
                const SizedBox(height: 28),
                Row(children: [
                  Expanded(
                      child: Text('Buy next',
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700))),
                  if (materials.hasValue)
                    Text('${alerts.length} stock alerts',
                        style: theme.textTheme.bodySmall),
                ]),
                const SizedBox(height: 12),
                materials.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => TextButton(
                      onPressed: () => ref.invalidate(materialsProvider),
                      child: const Text('Retry loading materials')),
                  data: (items) => alerts.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(items.isEmpty
                              ? 'Add your first material to track stock.'
                              : 'Your materials are above minimum stock.'))
                      : Column(children: [
                          for (final item in alerts.take(3))
                            _StockCard(item: item, unit: units[item.unitId])
                        ]),
                ),
                const SizedBox(height: 20),
                Text('Quick add',
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Wrap(spacing: 12, runSpacing: 8, children: [
                  OutlinedButton.icon(
                      onPressed: () => context.push('/materials/new'),
                      icon: const Icon(Icons.add),
                      label: const Text('Material')),
                  OutlinedButton.icon(
                      onPressed: () => context.push('/products/new'),
                      icon: const Icon(Icons.add),
                      label: const Text('Product')),
                ]),
                const SizedBox(height: 24),
                Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                        color: blush, borderRadius: BorderRadius.circular(20)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Best seller this month',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(month, style: theme.textTheme.bodySmall),
                          const SizedBox(height: 14),
                          Row(children: [
                            Icon(Icons.favorite_border_rounded, color: rose),
                            const SizedBox(width: 12),
                            const Expanded(
                                child: Text(
                                    'Complete sales tracking to see your monthly best seller.'))
                          ]),
                        ])),
              ])),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard(
      {required this.label,
      required this.count,
      required this.icon,
      required this.color,
      required this.accent,
      required this.onTap});
  final String label;
  final int? count;
  final IconData icon;
  final Color color, accent;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(
      child: Material(
          color: color,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
              onTap: onTap,
              child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 18),
                  child: Column(children: [
                    Icon(icon, color: accent, size: 26),
                    const SizedBox(height: 8),
                    AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        child: Text(count?.toString() ?? '—',
                            key: ValueKey(count),
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold))),
                    Text(label,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall),
                  ])))));
}

class _StockCard extends StatelessWidget {
  const _StockCard({required this.item, required this.unit});
  final MaterialEntity item;
  final String? unit;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final out = item.isOutOfStock;
    final needed = math.max(0.0, item.reorderLevel - item.quantityOnHand);
    final suffix = unit == null ? '' : ' $unit';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.2))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
          onTap: () =>
              context.push('/materials/${Uri.encodeComponent(item.id)}'),
          child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                MaterialPhoto(path: item.imagePath, size: 64),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(item.name,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 5),
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                              color: dark
                                  ? const Color(0xFF533B36)
                                  : out
                                      ? const Color(0xFFFFE3E4)
                                      : const Color(0xFFFFEBD0),
                              borderRadius: BorderRadius.circular(12)),
                          child: Text(out ? 'Out of stock' : 'Low stock',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: dark
                                      ? const Color(0xFFFFC5AA)
                                      : out
                                          ? const Color(0xFF9C303C)
                                          : const Color(0xFF8A4B13)))),
                      const SizedBox(height: 5),
                      Text(
                          '${_quantity(item.quantityOnHand)} left · minimum ${_quantity(item.reorderLevel)}$suffix',
                          style: Theme.of(context).textTheme.bodySmall),
                      Text(
                          needed == 0
                              ? 'At minimum stock'
                              : 'Need ${_quantity(needed)}$suffix',
                          style: Theme.of(context).textTheme.bodyMedium),
                    ])),
                const Icon(Icons.chevron_right, size: 20),
              ]))),
    );
  }
}

class _StockAlertsScreen extends ConsumerWidget {
  const _StockAlertsScreen();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final units = {
      for (final unit in ref.watch(unitsProvider).asData?.value ?? [])
        unit.id: unit.symbol
    };
    return Scaffold(
        appBar: AppBar(title: const Text('Stock alerts')),
        body: ref.watch(materialsProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                  child: TextButton(
                      onPressed: () => ref.invalidate(materialsProvider),
                      child: const Text('Retry loading alerts'))),
              data: (items) {
                final alerts = items
                    .where((item) => item.isLowStock || item.isOutOfStock)
                    .toList()
                  ..sort((a, b) => a.isOutOfStock == b.isOutOfStock
                      ? a.quantityOnHand.compareTo(b.quantityOnHand)
                      : a.isOutOfStock
                          ? -1
                          : 1);
                return alerts.isEmpty
                    ? const Center(child: Text('No stock alerts'))
                    : ListView(padding: const EdgeInsets.all(16), children: [
                        for (final item in alerts)
                          _StockCard(item: item, unit: units[item.unitId])
                      ]);
              },
            ));
  }
}
