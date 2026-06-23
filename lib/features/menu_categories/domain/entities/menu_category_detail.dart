class MenuCategoryDetail {
  const MenuCategoryDetail({
    required this.categoryId,
    required this.branchId,
    required this.name,
    required this.sortOrder,
    required this.isActive,
    this.description,
  });

  final String categoryId;
  final String branchId;
  final String name;
  final String? description;
  final int sortOrder;
  final bool isActive;

  MenuCategoryDetail copyWith({
    String? name,
    String? description,
    int? sortOrder,
    bool? isActive,
    bool clearDescription = false,
  }) =>
      MenuCategoryDetail(
        categoryId:  categoryId,
        branchId:    branchId,
        name:        name        ?? this.name,
        description: clearDescription ? null : (description ?? this.description),
        sortOrder:   sortOrder   ?? this.sortOrder,
        isActive:    isActive    ?? this.isActive,
      );
}
