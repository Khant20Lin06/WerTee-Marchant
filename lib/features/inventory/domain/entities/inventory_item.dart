class InventoryItem {
  const InventoryItem({
    required this.itemId,
    required this.name,
    required this.currentStock,
    required this.unit,
    required this.lowStockThreshold,
    this.categoryName = '',
    this.attentionLevel = '',
  });

  final String itemId;
  final String name;
  final int currentStock;
  final String unit;
  final int lowStockThreshold;
  final String categoryName;
  final String attentionLevel;

  bool get isLowStock => currentStock <= lowStockThreshold;
  bool get isOutOfStock => currentStock == 0;
}
