class MerchantProfile {
  const MerchantProfile({
    required this.merchantId,
    required this.name,
    required this.phone,
    required this.storeType,
    required this.status,
    this.supportPhone,
  });

  final String merchantId;
  final String name;
  final String phone;
  final String storeType;
  final String status;
  final String? supportPhone;

  bool get isActive    => status.toUpperCase() == 'ACTIVE';
  bool get isPending   => status.toUpperCase() == 'PENDING';
  bool get isSuspended => status.toUpperCase() == 'SUSPENDED';

  MerchantProfile copyWith({
    String? name,
    String? supportPhone,
    String? storeType,
    bool clearSupportPhone = false,
  }) =>
      MerchantProfile(
        merchantId:   merchantId,
        name:         name         ?? this.name,
        phone:        phone,
        storeType:    storeType    ?? this.storeType,
        status:       status,
        supportPhone: clearSupportPhone
            ? null
            : (supportPhone ?? this.supportPhone),
      );
}
