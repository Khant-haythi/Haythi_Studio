import '../repositories/product_repository.dart';

class AddProductStock {
  const AddProductStock(this.repository);
  final ProductRepository repository;
  Future<void> call(String id, int quantity) {
    if (id.trim().isEmpty || quantity <= 0 || quantity > 1000000) {
      throw ArgumentError('Enter a quantity between 1 and 1,000,000.');
    }
    return repository.addStock(id, quantity);
  }
}
