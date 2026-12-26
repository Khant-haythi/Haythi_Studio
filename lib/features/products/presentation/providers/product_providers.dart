import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/database_provider.dart';
import '../../data/data_sources/local/product_local_data_source.dart';
import '../../data/repositories/product_repository_impl.dart';
import '../../domain/repositories/product_repository.dart';
import '../../domain/entities/product_summary.dart';
import '../../domain/use_cases/add_product.dart';
import '../../domain/use_cases/add_product_stock.dart';

final addProductStockProvider =
    Provider((ref) => AddProductStock(ref.watch(productRepositoryProvider)));

final productLocalDataSourceProvider =
    Provider((ref) => ProductLocalDataSource(ref.watch(appDatabaseProvider)));
final productRepositoryProvider = Provider<ProductRepository>(
    (ref) => ProductRepositoryImpl(ref.watch(productLocalDataSourceProvider)));
final addProductProvider =
    Provider((ref) => AddProduct(ref.watch(productRepositoryProvider)));

final productsProvider = StreamProvider.autoDispose<List<ProductSummary>>(
  (ref) => ref.watch(productRepositoryProvider).watchProducts(),
);
