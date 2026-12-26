import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../inventory/presentation/providers/inventory_providers.dart';
import '../../../inventory/presentation/widgets/material_photo.dart';
import '../../../../core/storage/local_photo_storage.dart';
import '../../domain/entities/product_draft.dart';
import '../../domain/use_cases/calculate_product_cost.dart';
import '../providers/product_providers.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  const AddProductScreen({super.key});
  @override
  ConsumerState<AddProductScreen> createState() => _AddProductState();
}

class _AddProductState extends ConsumerState<AddProductScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _description = TextEditingController();
  String? _category;
  final _profit = TextEditingController(text: '8000'),
      _labor = TextEditingController(text: '0'),
      _delivery = TextEditingController(text: '0'),
      _packaging = TextEditingController(text: '0');
  final Map<String, TextEditingController> _recipe = {};
  String? _photo;
  bool _saving = false;
  @override
  void dispose() {
    for (final controller in [
      _name,
      _description,
      _profit,
      _labor,
      _delivery,
      _packaging,
      ..._recipe.values
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (_recipe.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Add at least one recipe material.')));
      return;
    }
    setState(() => _saving = true);
    try {
      final addProduct = ref.read(addProductProvider);
      final costs = {
        for (final item in ref.read(materialsProvider).requireValue)
          item.id: item.averageUnitCost
      };
      final estimate = _calculatePricing(costs);
      await LocalPhotoStorage.saveWithPhoto(
        _photo,
        (path) => addProduct(ProductDraft(
          id: '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}',
          name: _name.text,
          category: _category!,
          description: _description.text.trim(),
          imagePath: path,
          sellingPrice: estimate.totalCost + estimate.profit,
          laborCost: int.parse(_labor.text),
          additionalCost:
              int.parse(_delivery.text) + int.parse(_packaging.text),
          recipe: {
            for (final entry in _recipe.entries)
              entry.key: double.parse(entry.value.text)
          },
        )),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Product and recipe saved. Ready stock starts at 0.')));
        context.pop();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save product: $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  ProductCostEstimate _calculatePricing(Map<String, int> costs) {
    final recipe = _recipe.entries
        .map((entry) => RecipeCostItem(
              quantity: double.parse(entry.value.text),
              averageUnitCost: costs[entry.key] ??
                  (throw StateError('A material is unavailable.')),
            ))
        .toList();
    final labor = int.parse(_labor.text);
    final additional = int.parse(_delivery.text) + int.parse(_packaging.text);
    final profit = int.parse(_profit.text);
    if (profit < 0) throw ArgumentError('Profit cannot be negative.');
    final cost = const CalculateProductCost()(
        materials: recipe,
        sellingPrice: 0,
        laborCost: labor,
        additionalCost: additional);
    return const CalculateProductCost()(
        materials: recipe,
        sellingPrice: cost.totalCost + profit,
        laborCost: labor,
        additionalCost: additional);
  }

  Widget _priceRow(String label, int amount) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(child: Text(label)),
          Text(
              '${MaterialLocalizations.of(context).formatDecimal(amount)} MMK'),
        ]),
      );

  Widget _money(TextEditingController controller, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
            controller: controller,
            enabled: !_saving,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: label, suffixText: 'MMK'),
            onChanged: (_) => setState(() {}),
            validator: (value) => (int.tryParse(value ?? '') ?? -1) < 0
                ? 'Enter a whole amount of zero or more'
                : null),
      );
  @override
  Widget build(BuildContext context) {
    final materials = ref.watch(materialsProvider);
    final units = ref.watch(unitsProvider);
    return PopScope(
        canPop: !_saving,
        child: Scaffold(
          appBar: AppBar(title: const Text('Add Product')),
          body: materials.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) =>
                  const Center(child: Text('Could not load materials.')),
              data: (items) => units.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) =>
                      const Center(child: Text('Could not load units.')),
                  data: (unitItems) {
                    final byId = {for (final item in items) item.id: item};
                    final unitMap = {
                      for (final item in unitItems) item.id: item
                    };
                    ProductCostEstimate? estimate;
                    try {
                      estimate = _calculatePricing({
                        for (final item in items) item.id: item.averageUnitCost
                      });
                    } catch (_) {
                      // Wait for valid recipe quantities and costs.
                    }
                    return Form(
                        key: _form,
                        child: ListView(
                            padding: const EdgeInsets.all(20),
                            children: [
                              MaterialPhotoPicker(
                                  path: _photo,
                                  enabled: !_saving,
                                  onChanged: (path) =>
                                      setState(() => _photo = path)),
                              const SizedBox(height: 20),
                              Text('Your creation',
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 16),
                              TextFormField(
                                  controller: _name,
                                  enabled: !_saving,
                                  maxLength: 150,
                                  decoration: const InputDecoration(
                                      labelText: 'Product name'),
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                          ? 'Enter a name'
                                          : null),
                              DropdownButtonFormField<String>(
                                decoration: const InputDecoration(
                                    labelText: 'Product category'),
                                hint: const Text('Choose a category'),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'Earrings',
                                      child: Text('Earrings')),
                                  DropdownMenuItem(
                                      value: 'Necklace',
                                      child: Text('Necklace')),
                                  DropdownMenuItem(
                                      value: 'Bracelet',
                                      child: Text('Bracelet')),
                                ],
                                onChanged: _saving
                                    ? null
                                    : (value) =>
                                        setState(() => _category = value),
                                validator: (value) =>
                                    value == null ? 'Choose a category' : null,
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                  controller: _description,
                                  enabled: !_saving,
                                  maxLines: 3,
                                  decoration: const InputDecoration(
                                      labelText: 'Description (optional)')),
                              const SizedBox(height: 24),
                              Text('Recipe for one product',
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              const Text(
                                  'For earrings sold as a pair, enter materials for one pair.'),
                              const SizedBox(height: 12),
                              if (items.isEmpty)
                                const Text(
                                    'Add materials in Inventory before creating a recipe.'),
                              for (final entry in _recipe.entries)
                                Card(
                                    child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Row(children: [
                                          Expanded(
                                              child: TextFormField(
                                                  controller: entry.value,
                                                  enabled: !_saving,
                                                  keyboardType:
                                                      const TextInputType
                                                          .numberWithOptions(
                                                          decimal: true),
                                                  decoration: InputDecoration(
                                                      labelText: byId[entry.key]
                                                              ?.name ??
                                                          'Unavailable material',
                                                      suffixText: unitMap[
                                                              byId[entry.key]
                                                                  ?.unitId]
                                                          ?.symbol),
                                                  onChanged: (_) =>
                                                      setState(() {}),
                                                  validator: (text) {
                                                    final quantity =
                                                        double.tryParse(
                                                            text ?? '');
                                                    if (!byId
                                                        .containsKey(entry.key))
                                                      return 'Remove unavailable material';
                                                    if (quantity == null ||
                                                        !quantity.isFinite ||
                                                        quantity <= 0)
                                                      return 'Enter a positive quantity';
                                                    if (unitMap[byId[entry.key]
                                                                    ?.unitId]
                                                                ?.allowsDecimal ==
                                                            false &&
                                                        quantity !=
                                                            quantity
                                                                .roundToDouble())
                                                      return 'Enter a whole quantity';
                                                    return null;
                                                  })),
                                          IconButton(
                                              tooltip: 'Remove material',
                                              onPressed: _saving
                                                  ? null
                                                  : () => setState(() {
                                                        _recipe
                                                            .remove(entry.key)
                                                            ?.dispose();
                                                      }),
                                              icon: const Icon(Icons.close)),
                                        ]))),
                              OutlinedButton.icon(
                                  icon: const Icon(Icons.add),
                                  label: const Text('Add Recipe Material'),
                                  onPressed: _saving
                                      ? null
                                      : () async {
                                          final id = await showModalBottomSheet<
                                                  String>(
                                              context: context,
                                              showDragHandle: true,
                                              builder: (sheetContext) =>
                                                  SafeArea(
                                                      child: ListView(
                                                          shrinkWrap: true,
                                                          children: [
                                                        for (final item in items
                                                            .where((item) =>
                                                                !_recipe
                                                                    .containsKey(
                                                                        item
                                                                            .id)))
                                                          ListTile(
                                                              title: Text(
                                                                  item.name),
                                                              subtitle: Text(
                                                                  '${item.averageUnitCost} MMK / ${unitMap[item.unitId]?.symbol ?? 'unit'}'),
                                                              onTap: () =>
                                                                  Navigator.pop(
                                                                      sheetContext,
                                                                      item.id)),
                                                        if (items.every(
                                                            (item) => _recipe
                                                                .containsKey(
                                                                    item.id)))
                                                          const ListTile(
                                                              title: Text(
                                                                  'No more materials available')),
                                                      ])));
                                          if (id != null && mounted)
                                            setState(() => _recipe[id] =
                                                TextEditingController(
                                                    text: '1'));
                                        }),
                              const SizedBox(height: 24),
                              Text('Set your selling price',
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 16),
                              const Text(
                                  'Enter costs for one product and the profit you want.'),
                              const SizedBox(height: 16),
                              _money(_delivery, 'Delivery share per product'),
                              _money(_packaging, 'Packaging per product'),
                              _money(_labor, 'Labor cost'),
                              _money(_profit, 'Profit you want'),
                              AnimatedSize(
                                  duration:
                                      MediaQuery.disableAnimationsOf(context)
                                          ? Duration.zero
                                          : const Duration(milliseconds: 200),
                                  child: Card(
                                      child: Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: estimate == null
                                              ? const Text(
                                                  'Complete your recipe and costs to calculate the selling price.')
                                              : Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                      _priceRow(
                                                          'Materials',
                                                          estimate
                                                              .materialCost),
                                                      _priceRow(
                                                          'Labor',
                                                          int.parse(
                                                              _labor.text)),
                                                      _priceRow(
                                                          'Delivery share',
                                                          int.parse(
                                                              _delivery.text)),
                                                      _priceRow(
                                                          'Packaging',
                                                          int.parse(
                                                              _packaging.text)),
                                                      const Divider(height: 24),
                                                      _priceRow('Total cost',
                                                          estimate.totalCost),
                                                      _priceRow('Your profit',
                                                          estimate.profit),
                                                      const SizedBox(
                                                          height: 16),
                                                      Container(
                                                        width: double.infinity,
                                                        padding:
                                                            const EdgeInsets
                                                                .all(16),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: Theme.of(context)
                                                                      .brightness ==
                                                                  Brightness
                                                                      .dark
                                                              ? const Color(
                                                                  0xFF503440)
                                                              : const Color(
                                                                  0xFFF7E1E7),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(16),
                                                        ),
                                                        child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              const Text(
                                                                  'Selling price'),
                                                              Text(
                                                                  '${MaterialLocalizations.of(context).formatDecimal(estimate.totalCost + estimate.profit)} MMK',
                                                                  style: Theme.of(
                                                                          context)
                                                                      .textTheme
                                                                      .headlineSmall
                                                                      ?.copyWith(
                                                                          fontWeight:
                                                                              FontWeight.bold)),
                                                            ]),
                                                      ),
                                                      ExpansionTile(
                                                        tilePadding:
                                                            EdgeInsets.zero,
                                                        title: const Text(
                                                            'How this price is calculated'),
                                                        children: [
                                                          const Text(
                                                              'Selling price = total cost + your profit. Include delivery only if you cover it and it is not already included in material costs.'),
                                                          const SizedBox(
                                                              height: 8),
                                                          Text(estimate
                                                                      .marginPercent ==
                                                                  null
                                                              ? 'Margin is unavailable for a zero selling price.'
                                                              : 'Profit is ${estimate.marginPercent!.toStringAsFixed(1)}% of your selling price.'),
                                                        ],
                                                      ),
                                                    ])))),
                              const SizedBox(height: 20),
                              FilledButton(
                                  onPressed: _saving ? null : _save,
                                  style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF8F4B5C),
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size.fromHeight(50)),
                                  child: Text(
                                      _saving ? 'Saving...' : 'Save Product')),
                              const SizedBox(height: 24),
                            ]));
                  })),
        ));
  }
}
