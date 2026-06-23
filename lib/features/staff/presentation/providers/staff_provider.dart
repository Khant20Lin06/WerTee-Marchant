import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../data/datasources/staff_remote_data_source.dart';
import '../../domain/entities/staff_member.dart';

final staffDataSourceProvider = Provider<StaffRemoteDataSource>(
  (ref) => StaffRemoteDataSource(ref.watch(apiClientProvider)),
);

class StaffState {
  const StaffState({
    this.members = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<StaffMember> members;
  final bool isLoading;
  final String? errorMessage;

  StaffState copyWith({
    List<StaffMember>? members,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) =>
      StaffState(
        members: members ?? this.members,
        isLoading: isLoading ?? this.isLoading,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

final staffControllerProvider =
    StateNotifierProvider<StaffController, StaffState>(
  (ref) => StaffController(ref.watch(staffDataSourceProvider)),
);

class StaffController extends StateNotifier<StaffState> {
  StaffController(this._ds) : super(const StaffState()) {
    load();
  }

  final StaffRemoteDataSource _ds;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final members = await _ds.listStaff();
      state = state.copyWith(members: members, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapError(e).message,
      );
    }
  }

  Future<bool> invite({
    required String phone,
    required String displayName,
    required StaffRole role,
    required String password,
    List<String> branchIds = const [],
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final member = await _ds.inviteStaff(
        phone: phone,
        displayName: displayName,
        role: role,
        password: password,
        branchIds: branchIds,
      );
      state = state.copyWith(
        members: [...state.members, member],
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapError(e).message,
      );
      return false;
    }
  }

  Future<bool> updateRole(String staffId, StaffRole role) async {
    try {
      final updated = await _ds.updateStaff(staffId, role: role);
      state = state.copyWith(
        members: state.members
            .map((m) => m.id == staffId ? updated : m)
            .toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<bool> toggleActive(String staffId, bool activate) async {
    final newStatus =
        activate ? StaffStatus.active : StaffStatus.suspended;
    try {
      final updated = await _ds.updateStaff(staffId, status: newStatus);
      state = state.copyWith(
        members: state.members
            .map((m) => m.id == staffId ? updated : m)
            .toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<bool> remove(String staffId) async {
    try {
      await _ds.removeStaff(staffId);
      state = state.copyWith(
        members: state.members.where((m) => m.id != staffId).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
      return false;
    }
  }

  void clearError() => state = state.copyWith(clearError: true);
}
