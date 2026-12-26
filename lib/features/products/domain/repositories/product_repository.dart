import '../entities/product_draft.dart';
import '../entities/product_summary.dart';

abstract interface class ProductRepository {
  Future<void> addProduct(ProductDraft product);
  Stream<List<ProductSummary>> watchProducts();
  Future<void> addStock(String id, int quantity);
}
