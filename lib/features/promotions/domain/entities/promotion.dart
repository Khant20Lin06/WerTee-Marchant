enum PromotionDiscountType { percentage, fixed, freeDelivery }

class Promotion {
  const Promotion({
    required this.promotionId,
    required this.branchId,
    required this.code,
    required this.name,
    this.description,
    required this.discountType,
    required this.discountValue,
    required this.minimumSubtotalAmount,
    this.maximumDiscountAmount,
    this.perCustomerLimit,
    this.startsAt,
    this.endsAt,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String promotionId;
  final String branchId;
  final String code;
  final String name;
  final String? description;
  final PromotionDiscountType discountType;
  final double discountValue;
  final double minimumSubtotalAmount;
  final double? maximumDiscountAmount;
  final int? perCustomerLimit;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isExpired => endsAt != null && DateTime.now().isAfter(endsAt!);
  bool get isLive => isActive && !isExpired;

  static Promotion fromJson(Map<String, dynamic> j) {
    PromotionDiscountType type;
    switch ((j['discountType'] as String).toUpperCase()) {
      case 'PERCENTAGE':
        type = PromotionDiscountType.percentage;
        break;
      case 'FREE_DELIVERY':
        type = PromotionDiscountType.freeDelivery;
        break;
      default:
        type = PromotionDiscountType.fixed;
    }
    return Promotion(
      promotionId: j['id'] as String? ?? j['promotionId'] as String? ?? '',
      branchId: j['branchId'] as String? ?? '',
      code: j['code'] as String,
      name: j['name'] as String,
      description: j['description'] as String?,
      discountType: type,
      discountValue: double.tryParse(j['discountValue'].toString()) ?? 0,
      minimumSubtotalAmount:
          double.tryParse(j['minimumSubtotalAmount'].toString()) ?? 0,
      maximumDiscountAmount: j['maximumDiscountAmount'] != null
          ? double.tryParse(j['maximumDiscountAmount'].toString())
          : null,
      perCustomerLimit: j['perCustomerLimit'] as int?,
      startsAt: j['startsAt'] != null
          ? DateTime.tryParse(j['startsAt'] as String)
          : null,
      endsAt: j['endsAt'] != null
          ? DateTime.tryParse(j['endsAt'] as String)
          : null,
      isActive: j['isActive'] as bool? ?? false,
      createdAt: DateTime.parse(j['createdAt'] as String),
      updatedAt: DateTime.parse(j['updatedAt'] as String),
    );
  }
}
