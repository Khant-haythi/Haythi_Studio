import 'package:drift/drift.dart';
import 'app_database.dart';

Future<void> seedDemoData(AppDatabase database) {
  return database.transaction(() async {
    final materials = [
      (
        id: 'demo-rose-quartz',
        name: 'Demo Rose Quartz',
        category: 'category-beads',
        quantity: 40.0,
        reorder: 10.0,
        cost: 500
      ),
      (
        id: 'demo-pearl',
        name: 'Demo Pearl Bead',
        category: 'category-beads',
        quantity: 5.0,
        reorder: 20.0,
        cost: 300
      ),
      (
        id: 'demo-hooks',
        name: 'Demo Earring Hook',
        category: 'category-findings',
        quantity: 0.0,
        reorder: 10.0,
        cost: 100
      ),
      (
        id: 'demo-spacers',
        name: 'Demo Spacer Bead',
        category: 'category-findings',
        quantity: 60.0,
        reorder: 15.0,
        cost: 50
      ),
    ];
    for (final item in materials) {
      await database.into(database.materials).insert(
            MaterialsCompanion.insert(
              id: item.id,
              name: item.name,
              categoryId: item.category,
              unitId: 'unit-pcs',
              quantityOnHand: Value(item.quantity),
              reorderLevel: Value(item.reorder),
              averageUnitCost: Value(item.cost),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }

    final products = [
      (
        id: 'demo-quartz-earrings',
        name: 'Demo Rose Quartz Earrings',
        category: 'Earrings',
        price: 3000,
        labor: 500,
        recipe: {'demo-rose-quartz': 2.0, 'demo-hooks': 2.0}
      ),
      (
        id: 'demo-pearl-earrings',
        name: 'Demo Pearl Earrings',
        category: 'Earrings',
        price: 2500,
        labor: 400,
        recipe: {'demo-pearl': 2.0, 'demo-hooks': 2.0}
      ),
      (
        id: 'demo-quartz-bracelet',
        name: 'Demo Rose Quartz Bracelet',
        category: 'Bracelets',
        price: 12000,
        labor: 1000,
        recipe: {'demo-rose-quartz': 16.0, 'demo-spacers': 4.0}
      ),
      (
        id: 'demo-pearl-bracelet',
        name: 'Demo Pearl Bracelet',
        category: 'Bracelets',
        price: 9000,
        labor: 800,
        recipe: {'demo-pearl': 18.0, 'demo-spacers': 4.0}
      ),
    ];
    for (final item in products) {
      await database.into(database.products).insert(
            ProductsCompanion.insert(
              id: item.id,
              name: item.name,
              category: item.category,
              sellingPrice: item.price,
              laborCost: Value(item.labor),
              description: const Value('Demo product for exploring the app.'),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      for (final entry in item.recipe.entries) {
        await database.into(database.productMaterials).insert(
              ProductMaterialsCompanion.insert(
                productId: item.id,
                materialId: entry.key,
                quantity: entry.value,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    }
  });
}
