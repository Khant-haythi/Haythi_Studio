import 'package:drift/drift.dart';
import 'app_database.dart';

Future<void> attachDemoPhotos(AppDatabase database) {
  return database.transaction(() async {
    const materials = [
      'demo-rose-quartz',
      'demo-pearl',
      'demo-hooks',
      'demo-spacers'
    ];
    const products = [
      'demo-quartz-earrings',
      'demo-pearl-earrings',
      'demo-quartz-bracelet',
      'demo-pearl-bracelet'
    ];
    for (var index = 0; index < materials.length; index++) {
      await (database.update(database.materials)
            ..where((row) =>
                row.id.equals(materials[index]) & row.imagePath.isNull()))
          .write(MaterialsCompanion(
              imagePath: Value('assets/demo/photo-$index.jpg')));
    }
    for (var index = 0; index < products.length; index++) {
      await (database.update(database.products)
            ..where((row) =>
                row.id.equals(products[index]) & row.imagePath.isNull()))
          .write(ProductsCompanion(
              imagePath: Value('assets/demo/photo-${index + 4}.jpg')));
    }
  });
}
