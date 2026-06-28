import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/providers/active_branch_provider.dart';
import '../../../../shared/providers/branch_provider.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
import '../providers/availability_provider.dart';

class AvailabilityScreen extends ConsumerWidget {
  const AvailabilityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branchAsync = ref.watch(activeBranchIdProvider);

    return branchAsync.when(
      loading: () => const Scaffold(
        body: Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text(e.toString(), style: AppTextStyles.body)),
      ),
      data: (branchId) => branchId.isEmpty
          ? const _NoBranch()
          : _AvailabilityBody(branchId: branchId),
    );
  }
}

// ── No branch ─────────────────────────────────────────────────────────────────

class _NoBranch extends StatelessWidget {
  const _NoBranch();

  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      title: 'Availability',
      sidebar: const MerchantSidebar(),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.store_outlined, size: 56, color: context.appColors.textMuted),
            const SizedBox(height: Spacing.base),
            const Text('No branch found', style: AppTextStyles.sectionHead),
            const SizedBox(height: Spacing.xs),
            const Text('Please set up a branch in Settings.',
                style: AppTextStyles.body),
          ],
        ),
      ),
    );
  }
}

// ── Main body ─────────────────────────────────────────────────────────────────

class _AvailabilityBody extends ConsumerWidget {
  const _AvailabilityBody({required this.branchId});
  final String branchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(availabilityControllerProvider(branchId));
    final notifier =
        ref.read(availabilityControllerProvider(branchId).notifier);

    return ResponsiveScaffold(
      title: 'Availability',
      sidebar: const MerchantSidebar(),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: notifier.load,
        child: _buildBody(context, state, notifier),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AvailabilityState state,
    AvailabilityController notifier,
  ) {
    if (state.isLoading && state.branch == null) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (state.errorMessage != null && state.branch == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.screenH),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.wifi_off_rounded,
                size: 48, color: context.appColors.textMuted),
            const SizedBox(height: Spacing.md),
            Text(state.errorMessage!, style: AppTextStyles.body),
            const SizedBox(height: Spacing.md),
            OutlinedButton(
                onPressed: notifier.load, child: const Text('Retry')),
          ]),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(Spacing.screenH),
      children: [
        // Error banner
        if (state.errorMessage != null) ...[
          _ErrorBanner(message: state.errorMessage!),
          const SizedBox(height: Spacing.base),
        ],

        // Status card
        _StatusCard(
          isOpen: state.isOpen,
          isToggling: state.isToggling,
          onToggle: () => _confirmToggle(context, state, notifier),
        ),

        const SizedBox(height: Spacing.base),

        // Operating hours schedule
        _ScheduleCard(
          branchId: branchId,
          initialSchedule: state.effectiveSchedule,
          isSaving: state.isSavingSchedule,
          scheduleError: state.scheduleError,
          scheduleSaved: state.scheduleSaved,
          onSave: notifier.saveSchedule,
        ),
      ],
    );
  }

  Future<void> _confirmToggle(
    BuildContext context,
    AvailabilityState state,
    AvailabilityController notifier,
  ) async {
    final willOpen = !state.isOpen;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Spacing.radiusLg)),
        title: Text(
          willOpen ? 'Open store?' : 'Close store?',
          style: AppTextStyles.sectionHead,
        ),
        content: Text(
          willOpen
              ? 'Customers will be able to place orders from your store.'
              : 'Customers will not be able to place new orders until you reopen.',
          style: AppTextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor:
                  willOpen ? AppColors.success : AppColors.danger,
            ),
            child: Text(willOpen ? 'Open' : 'Close'),
          ),
        ],
      ),
    );
    if (confirmed == true) notifier.toggle();
  }
}

// ── Status card ───────────────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.isOpen,
    required this.isToggling,
    required this.onToggle,
  });

  final bool isOpen;
  final bool isToggling;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final color = isOpen ? AppColors.success : c.textMuted;
    final bg = isOpen ? c.successBg : c.subtle;
    final borderColor = isOpen ? AppColors.success.withAlpha(60) : c.border;

    return Container(
      padding: const EdgeInsets.all(Spacing.lg),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 2),
            ),
            child: Icon(
              isOpen ? Icons.storefront_rounded : Icons.store_outlined,
              size: 32,
              color: color,
            ),
          ),
          const SizedBox(height: Spacing.md),
          Text(
            isOpen ? 'Store is Open' : 'Store is Closed',
            style: AppTextStyles.title,
          ),
          const SizedBox(height: Spacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: Spacing.md, vertical: 4),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(Spacing.radiusPill),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              isOpen ? 'Accepting orders' : 'Not accepting orders',
              style: AppTextStyles.eyebrow.copyWith(color: color),
            ),
          ),
          const SizedBox(height: Spacing.lg),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: isToggling
                ? Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          color: color, strokeWidth: 2),
                    ),
                  )
                : FilledButton.icon(
                    onPressed: onToggle,
                    icon: Icon(
                      isOpen
                          ? Icons.pause_circle_outline_rounded
                          : Icons.play_circle_outline_rounded,
                      size: 18,
                    ),
                    label: Text(
                      isOpen ? 'Close store' : 'Open store',
                      style: AppTextStyles.buttonLabel,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          isOpen ? AppColors.danger : AppColors.success,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(Spacing.radiusMd),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Schedule card ─────────────────────────────────────────────────────────────

class _ScheduleCard extends StatefulWidget {
  const _ScheduleCard({
    required this.branchId,
    required this.initialSchedule,
    required this.isSaving,
    required this.onSave,
    this.scheduleError,
    this.scheduleSaved = false,
  });

  final String branchId;
  final WeekSchedule initialSchedule;
  final bool isSaving;
  final String? scheduleError;
  final bool scheduleSaved;
  final Future<void> Function(WeekSchedule) onSave;

  @override
  State<_ScheduleCard> createState() => _ScheduleCardState();
}

class _ScheduleCardState extends State<_ScheduleCard> {
  late WeekSchedule _schedule;
  bool _dirty = false;

  static const _dayLabels = {
    'mon': 'Monday',
    'tue': 'Tuesday',
    'wed': 'Wednesday',
    'thu': 'Thursday',
    'fri': 'Friday',
    'sat': 'Saturday',
    'sun': 'Sunday',
  };

  @override
  void initState() {
    super.initState();
    _schedule = Map.from(widget.initialSchedule);
  }

  @override
  void didUpdateWidget(_ScheduleCard old) {
    super.didUpdateWidget(old);
    // Refresh local copy when backend saved successfully
    if (widget.scheduleSaved && !old.scheduleSaved) {
      setState(() {
        _schedule = Map.from(widget.initialSchedule);
        _dirty = false;
      });
    }
  }

  void _setOpen(String day, bool open) {
    setState(() {
      final current = _schedule[day]!;
      _schedule[day] = DaySchedule(
        open: open,
        openTime: current.openTime ?? '09:00',
        closeTime: current.closeTime ?? '22:00',
      );
      _dirty = true;
    });
  }

  void _setTime(String day, bool isOpenTime) async {
    final current = _schedule[day]!;
    final initial = _parseTime(
        isOpenTime ? (current.openTime ?? '09:00') : (current.closeTime ?? '22:00'));
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    final str =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      _schedule[day] = DaySchedule(
        open: current.open,
        openTime: isOpenTime ? str : current.openTime,
        closeTime: isOpenTime ? current.closeTime : str,
      );
      _dirty = true;
    });
  }

  TimeOfDay _parseTime(String t) {
    final parts = t.split(':');
    return TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 9,
        minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.schedule_rounded,
                size: 16, color: AppColors.primary),
            const SizedBox(width: Spacing.sm),
            const Expanded(
              child: Text('Operating Hours',
                  style: AppTextStyles.sectionHead),
            ),
            if (_dirty)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: Spacing.sm, vertical: 2),
                decoration: BoxDecoration(
                  color: c.warningBg,
                  borderRadius: BorderRadius.circular(Spacing.radiusPill),
                ),
                child: Text('Unsaved',
                    style: AppTextStyles.meta
                        .copyWith(color: AppColors.warning)),
              ),
          ]),
          const SizedBox(height: Spacing.md),

          // Day rows
          ...kWeekDays.map((day) => _DayRow(
                day: day,
                label: _dayLabels[day]!,
                schedule: _schedule[day]!,
                onToggle: (v) => _setOpen(day, v),
                onTapOpen: () => _setTime(day, true),
                onTapClose: () => _setTime(day, false),
              )),

          const SizedBox(height: Spacing.md),

          // Error
          if (widget.scheduleError != null) ...[
            _ErrorBanner(message: widget.scheduleError!),
            const SizedBox(height: Spacing.sm),
          ],

          // Success
          if (widget.scheduleSaved && !_dirty) ...[
            Container(
              padding: const EdgeInsets.all(Spacing.sm),
              decoration: BoxDecoration(
                color: c.successBg,
                borderRadius: BorderRadius.circular(Spacing.radiusMd),
              ),
              child: Row(children: [
                const Icon(Icons.check_circle_rounded,
                    size: 14, color: AppColors.success),
                const SizedBox(width: Spacing.xs),
                Text('Schedule saved',
                    style: AppTextStyles.meta
                        .copyWith(color: AppColors.success)),
              ]),
            ),
            const SizedBox(height: Spacing.sm),
          ],

          // Save button
          SizedBox(
            width: double.infinity,
            height: 44,
            child: FilledButton(
              onPressed:
                  (_dirty && !widget.isSaving) ? _save : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: c.border,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Spacing.radiusMd),
                ),
              ),
              child: widget.isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Save schedule',
                      style: AppTextStyles.buttonLabel),
            ),
          ),
        ],
      ),
    );
  }

  void _save() => widget.onSave(_schedule);
}

// ── Day row ───────────────────────────────────────────────────────────────────

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.day,
    required this.label,
    required this.schedule,
    required this.onToggle,
    required this.onTapOpen,
    required this.onTapClose,
  });

  final String day;
  final String label;
  final DaySchedule schedule;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTapOpen;
  final VoidCallback onTapClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.sm),
      child: Row(
        children: [
          // Day label
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: AppTextStyles.body.copyWith(
                color: schedule.open
                    ? context.appColors.textPrimary
                    : context.appColors.textMuted,
              ),
            ),
          ),
          // Toggle
          Switch.adaptive(
            value: schedule.open,
            activeTrackColor: AppColors.primary,
            onChanged: onToggle,
          ),
          const SizedBox(width: Spacing.xs),
          // Time pickers (only when open)
          if (schedule.open) ...[
            _TimeChip(
              time: schedule.openTime ?? '09:00',
              onTap: onTapOpen,
            ),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: Spacing.xs),
              child: Text('–',
                  style: AppTextStyles.meta.copyWith(
                      color: context.appColors.textMuted)),
            ),
            _TimeChip(
              time: schedule.closeTime ?? '22:00',
              onTap: onTapClose,
            ),
          ] else
            Text('Closed',
                style: AppTextStyles.meta
                    .copyWith(color: context.appColors.textMuted)),
        ],
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({required this.time, required this.onTap});
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: Spacing.sm, vertical: 4),
          decoration: BoxDecoration(
            color: context.appColors.brandMuted,
            borderRadius: BorderRadius.circular(Spacing.radiusMd),
            border: Border.all(color: context.appColors.brandBorder),
          ),
          child: Text(
            time,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
}

// ── Shared helpers ────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(Spacing.md),
        decoration: BoxDecoration(
          color: context.appColors.dangerBg,
          borderRadius: BorderRadius.circular(Spacing.radiusMd),
          border: Border.all(color: AppColors.danger.withAlpha(60)),
        ),
        child: Row(children: [
          const Icon(Icons.error_outline_rounded,
              size: 16, color: AppColors.danger),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Text(message,
                style: AppTextStyles.body.copyWith(color: AppColors.danger)),
          ),
        ]),
      );
}
