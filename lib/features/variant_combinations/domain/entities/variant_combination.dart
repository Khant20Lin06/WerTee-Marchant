class VariantCombination {
  const VariantCombination({
    required this.combinationId,
    required this.menuItemId,
    this.name,
    this.sku,
    required this.selectedOptionIds,
    required this.isActive,
    required this.isStockTracked,
    this.stockQuantity,
    this.lowStockThreshold,
    required this.sortOrder,
  });

  final String combinationId;
  final String menuItemId;
  final String? name;
  final String? sku;
  final List<String> selectedOptionIds;
  final bool isActive;
  final bool isStockTracked;
  final int? stockQuantity;
  final int? lowStockThreshold;
  final int sortOrder;

  static VariantCombination fromJson(Map<String, dynamic> j) {
    final rawIds = j['selectedOptionIds'] as List<dynamic>?
        ?? (j['options'] as List<dynamic>?)
            ?.map((o) => (o is Map ? o['id'] ?? o['optionId'] : o).toString())
            .toList()
        ?? <dynamic>[];
    return VariantCombination(
      combinationId: j['id'] as String? ?? j['combinationId'] as String? ?? '',
      menuItemId: j['menuItemId'] as String? ?? '',
      name: j['name'] as String?,
      sku: j['sku'] as String?,
      selectedOptionIds: rawIds.map((e) => e.toString()).toList(),
      isActive: j['isActive'] as bool? ?? true,
      isStockTracked: j['isStockTracked'] as bool? ?? false,
      stockQuantity: j['stockQuantity'] as int?,
      lowStockThreshold: j['lowStockThreshold'] as int?,
      sortOrder: j['sortOrder'] as int? ?? 0,
    );
  }

  VariantCombination copyWith({
    String? name,
    String? sku,
    bool? isActive,
    bool? isStockTracked,
    int? stockQuantity,
    int? lowStockThreshold,
  }) =>
      VariantCombination(
        combinationId: combinationId,
        menuItemId: menuItemId,
        name: name ?? this.name,
        sku: sku ?? this.sku,
        selectedOptionIds: selectedOptionIds,
        isActive: isActive ?? this.isActive,
        isStockTracked: isStockTracked ?? this.isStockTracked,
        stockQuantity: stockQuantity ?? this.stockQuantity,
        lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
        sortOrder: sortOrder,
      );
}
