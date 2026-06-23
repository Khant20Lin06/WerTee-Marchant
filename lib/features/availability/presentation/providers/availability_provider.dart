import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../shared/providers/branch_provider.dart';
import '../../data/datasources/availability_remote_data_source.dart';

final availabilityDataSourceProvider =
    Provider<AvailabilityRemoteDataSource>(
  (ref) => AvailabilityRemoteDataSource(ref.watch(apiClientProvider)),
);

const kWeekDays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

WeekSchedule defaultSchedule() => {
      for (final d in kWeekDays)
        d: DaySchedule(
          open: d != 'sun',
          openTime: '09:00',
          closeTime: '22:00',
        ),
    };

class AvailabilityState {
  const AvailabilityState({
    this.branch,
    this.isLoading = false,
    this.isToggling = false,
    this.isSavingSchedule = false,
    this.errorMessage,
    this.scheduleError,
    this.scheduleSaved = false,
  });

  final Branch? branch;
  final bool isLoading;
  final bool isToggling;
  final bool isSavingSchedule;
  final String? errorMessage;
  final String? scheduleError;
  final bool scheduleSaved;

  bool get isOpen => branch?.isActive ?? false;

  WeekSchedule get effectiveSchedule =>
      branch?.operatingHours ?? defaultSchedule();

  AvailabilityState copyWith({
    Branch? branch,
    bool? isLoading,
    bool? isToggling,
    bool? isSavingSchedule,
    String? errorMessage,
    String? scheduleError,
    bool? scheduleSaved,
    bool clearError = false,
    bool clearScheduleError = false,
  }) =>
      AvailabilityState(
        branch: branch ?? this.branch,
        isLoading: isLoading ?? this.isLoading,
        isToggling: isToggling ?? this.isToggling,
        isSavingSchedule: isSavingSchedule ?? this.isSavingSchedule,
        errorMessage:
            clearError ? null : (errorMessage ?? this.errorMessage),
        scheduleError: clearScheduleError
            ? null
            : (scheduleError ?? this.scheduleError),
        scheduleSaved: scheduleSaved ?? this.scheduleSaved,
      );
}

class AvailabilityController
    extends StateNotifier<AvailabilityState> {
  AvailabilityController(this._ds, this._branchId)
      : super(const AvailabilityState()) {
    load();
  }

  final AvailabilityRemoteDataSource _ds;
  final String _branchId;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final branch = await _ds.getBranch(_branchId);
      state = state.copyWith(branch: branch, isLoading: false);
    } catch (e) {
      state = state.copyWith(
          isLoading: false, errorMessage: mapError(e).message);
    }
  }

  Future<void> toggle() async {
    if (state.branch == null || state.isToggling) return;
    final targetOpen = !state.isOpen;
    state = state.copyWith(isToggling: true, clearError: true);
    try {
      final updated =
          await _ds.setStatus(_branchId, open: targetOpen);
      state = state.copyWith(branch: updated, isToggling: false);
    } catch (e) {
      state = state.copyWith(
          isToggling: false, errorMessage: mapError(e).message);
    }
  }

  Future<void> saveSchedule(WeekSchedule schedule) async {
    state = state.copyWith(
        isSavingSchedule: true, clearScheduleError: true, scheduleSaved: false);
    try {
      final hoursJson = schedule.map((k, v) => MapEntry(k, v.toJson()));
      final updated = await _ds.saveSchedule(_branchId, hoursJson);
      state = state.copyWith(
          branch: updated, isSavingSchedule: false, scheduleSaved: true);
    } catch (e) {
      state = state.copyWith(
          isSavingSchedule: false,
          scheduleError: mapError(e).message);
    }
  }
}

final availabilityControllerProvider = StateNotifierProvider.autoDispose
    .family<AvailabilityController, AvailabilityState, String>(
  (ref, branchId) => AvailabilityController(
    ref.watch(availabilityDataSourceProvider),
    branchId,
  ),
);
