class MenuCategory {
  const MenuCategory({
    required this.categoryId,
    required this.name,
    required this.sortOrder,
    this.isActive = true,
  });

  final String categoryId;
  final String name;
  final int sortOrder;
  final bool isActive;
}

class MenuItem {
  const MenuItem({
    required this.itemId,
    required this.branchId,
    required this.name,
    required this.basePrice,
    required this.isAvailable,
    required this.isStockTracked,
    required this.isInStock,
    required this.isLowStock,
    required this.sortOrder,
    this.categoryId,
    this.description,
    this.imageUrl,
    this.sku,
    this.barcode,
    this.brand,
    this.stockQuantity,
    this.lowStockThreshold,
  });

  final String itemId;
  final String branchId;
  final String? categoryId;
  final String name;
  final String? description;
  final String? imageUrl;
  final String? sku;
  final String? barcode;
  final String? brand;
  final double basePrice;
  final bool isAvailable;
  final bool isStockTracked;
  final bool isInStock;
  final bool isLowStock;
  final int sortOrder;
  final int? stockQuantity;
  final int? lowStockThreshold;

  // backward-compat alias used by inventory screen
  double get price => basePrice;

  MenuItem copyWith({
    String? categoryId,
    String? name,
    String? description,
    String? imageUrl,
    String? sku,
    String? barcode,
    String? brand,
    double? basePrice,
    bool? isAvailable,
    bool? isStockTracked,
    bool? isInStock,
    bool? isLowStock,
    int? sortOrder,
    int? stockQuantity,
    int? lowStockThreshold,
    bool clearCategoryId = false,
    bool clearDescription = false,
    bool clearImageUrl = false,
    bool clearSku = false,
    bool clearBarcode = false,
    bool clearBrand = false,
    bool clearStockQuantity = false,
    bool clearLowStockThreshold = false,
  }) =>
      MenuItem(
        itemId: itemId,
        branchId: branchId,
        categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
        name: name ?? this.name,
        description:
            clearDescription ? null : (description ?? this.description),
        imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
        sku: clearSku ? null : (sku ?? this.sku),
        barcode: clearBarcode ? null : (barcode ?? this.barcode),
        brand: clearBrand ? null : (brand ?? this.brand),
        basePrice: basePrice ?? this.basePrice,
        isAvailable: isAvailable ?? this.isAvailable,
        isStockTracked: isStockTracked ?? this.isStockTracked,
        isInStock: isInStock ?? this.isInStock,
        isLowStock: isLowStock ?? this.isLowStock,
        sortOrder: sortOrder ?? this.sortOrder,
        stockQuantity: clearStockQuantity
            ? null
            : (stockQuantity ?? this.stockQuantity),
        lowStockThreshold: clearLowStockThreshold
            ? null
            : (lowStockThreshold ?? this.lowStockThreshold),
      );
}
