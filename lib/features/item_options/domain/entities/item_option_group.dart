enum OptionGroupKind { addOn, variantSelector }

class ItemOptionGroup {
  const ItemOptionGroup({
    required this.groupId,
    required this.menuItemId,
    required this.name,
    this.description,
    required this.kind,
    required this.minSelect,
    required this.maxSelect,
    required this.sortOrder,
    required this.isActive,
    this.options = const [],
  });

  final String groupId;
  final String menuItemId;
  final String name;
  final String? description;
  final OptionGroupKind kind;
  final int minSelect;
  final int maxSelect;
  final int sortOrder;
  final bool isActive;
  final List<ItemOption> options;

  bool get isRequired => minSelect > 0;
  bool get isMultiSelect => maxSelect > 1;

  static OptionGroupKind _parseKind(String raw) =>
      raw.toUpperCase() == 'VARIANT_SELECTOR'
          ? OptionGroupKind.variantSelector
          : OptionGroupKind.addOn;

  static ItemOptionGroup fromJson(Map<String, dynamic> j) => ItemOptionGroup(
        groupId: j['id'] as String? ?? j['groupId'] as String? ?? '',
        menuItemId: j['menuItemId'] as String? ?? '',
        name: j['name'] as String? ?? '',
        description: j['description'] as String?,
        kind: _parseKind(j['kind'] as String? ?? ''),
        minSelect: j['minSelect'] as int? ?? 0,
        maxSelect: j['maxSelect'] as int? ?? 1,
        sortOrder: j['sortOrder'] as int? ?? 0,
        isActive: j['isActive'] as bool? ?? true,
        options: (j['options'] as List<dynamic>?)
                ?.map((e) =>
                    ItemOption.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );

  ItemOptionGroup copyWith({
    String? name,
    String? description,
    OptionGroupKind? kind,
    int? minSelect,
    int? maxSelect,
    bool? isActive,
    List<ItemOption>? options,
  }) =>
      ItemOptionGroup(
        groupId: groupId,
        menuItemId: menuItemId,
        name: name ?? this.name,
        description: description ?? this.description,
        kind: kind ?? this.kind,
        minSelect: minSelect ?? this.minSelect,
        maxSelect: maxSelect ?? this.maxSelect,
        sortOrder: sortOrder,
        isActive: isActive ?? this.isActive,
        options: options ?? this.options,
      );
}

class ItemOption {
  const ItemOption({
    required this.optionId,
    required this.groupId,
    required this.name,
    required this.priceDelta,
    required this.isActive,
    required this.isStockTracked,
    this.stockQuantity,
    this.lowStockThreshold,
    required this.sortOrder,
    required this.isInStock,
    required this.isLowStock,
  });

  final String optionId;
  final String groupId;
  final String name;
  final double priceDelta;
  final bool isActive;
  final bool isStockTracked;
  final int? stockQuantity;
  final int? lowStockThreshold;
  final int sortOrder;
  final bool isInStock;
  final bool isLowStock;

  static ItemOption fromJson(Map<String, dynamic> j) => ItemOption(
        optionId: j['id'] as String? ?? j['optionId'] as String? ?? '',
        groupId:
            j['optionGroupId'] as String? ?? j['groupId'] as String? ?? '',
        name: j['name'] as String? ?? '',
        priceDelta:
            double.tryParse(j['priceDelta']?.toString() ?? '0') ?? 0,
        isActive: j['isActive'] as bool? ?? true,
        isStockTracked: j['isStockTracked'] as bool? ?? false,
        stockQuantity: j['stockQuantity'] as int?,
        lowStockThreshold: j['lowStockThreshold'] as int?,
        sortOrder: j['sortOrder'] as int? ?? 0,
        isInStock: j['isInStock'] as bool? ?? true,
        isLowStock: j['isLowStock'] as bool? ?? false,
      );

  ItemOption copyWith({
    String? name,
    double? priceDelta,
    bool? isActive,
    bool? isStockTracked,
    int? stockQuantity,
    int? lowStockThreshold,
  }) =>
      ItemOption(
        optionId: optionId,
        groupId: groupId,
        name: name ?? this.name,
        priceDelta: priceDelta ?? this.priceDelta,
        isActive: isActive ?? this.isActive,
        isStockTracked: isStockTracked ?? this.isStockTracked,
        stockQuantity: stockQuantity ?? this.stockQuantity,
        lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
        sortOrder: sortOrder,
        isInStock: isInStock,
        isLowStock: isLowStock,
      );
}
