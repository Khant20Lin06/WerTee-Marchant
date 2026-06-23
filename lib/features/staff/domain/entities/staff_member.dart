enum StaffRole { manager, cashier, kitchen }

enum StaffStatus { active, suspended, pending }

class StaffMember {
  const StaffMember({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.phone,
    required this.role,
    required this.status,
    required this.branchIds,
  });

  final String id;
  final String userId;
  final String displayName;
  final String phone;
  final StaffRole role;
  final StaffStatus status;
  final List<String> branchIds;

  bool get isActive => status == StaffStatus.active;

  StaffMember copyWith({
    String? id,
    String? userId,
    String? displayName,
    String? phone,
    StaffRole? role,
    StaffStatus? status,
    List<String>? branchIds,
  }) =>
      StaffMember(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        displayName: displayName ?? this.displayName,
        phone: phone ?? this.phone,
        role: role ?? this.role,
        status: status ?? this.status,
        branchIds: branchIds ?? this.branchIds,
      );
}
