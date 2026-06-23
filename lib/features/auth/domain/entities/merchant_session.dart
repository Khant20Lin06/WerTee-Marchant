enum MerchantOnboardingStatus { pending, active, suspended }

class MerchantSession {
  const MerchantSession({
    required this.userId,
    required this.merchantId,
    required this.displayName,
    required this.phone,
    required this.accessToken,
    required this.refreshToken,
    required this.merchantStatus,
  });

  final String userId;
  final String merchantId;
  final String displayName;
  final String phone;
  final String accessToken;
  final String refreshToken;
  final MerchantOnboardingStatus merchantStatus;

  bool get isPending => merchantStatus == MerchantOnboardingStatus.pending;
  bool get isActive => merchantStatus == MerchantOnboardingStatus.active;
  bool get isSuspended => merchantStatus == MerchantOnboardingStatus.suspended;
}
