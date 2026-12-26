class ProductSummary {
  const ProductSummary({
    required this.id,
    required this.name,
    required this.category,
    required this.sellingPrice,
    required this.readyStock,
    this.imagePath,
    this.description,
  });

  final String name;
  final String id;
  final String category;
  final int sellingPrice;
  final int readyStock;
  final String? imagePath;
  final String? description;
}
