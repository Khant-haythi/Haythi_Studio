import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/database_provider.dart';

final studioProductTotalsProvider =
    StreamProvider<({int products, int readyStock})>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final table = db.products;
  final count = table.id.count();
  final stock = table.readyStock.sum();
  final query = db.selectOnly(table)
    ..addColumns([count, stock])
    ..where(table.isActive.equals(true));
  return query.watchSingle().map(
        (row) =>
            (products: row.read(count) ?? 0, readyStock: row.read(stock) ?? 0),
      );
});
