import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_colors_ext.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../shared/widgets/app_error_banner.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';
import '../../domain/entities/staff_member.dart';
import '../providers/staff_provider.dart';

class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});

  @override
  ConsumerState<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends ConsumerState<StaffScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(staffControllerProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(staffControllerProvider);

    return ResponsiveScaffold(
      title: 'Staff',
      sidebar: const MerchantSidebar(),
      topBar: AppBar(
        title: const Text('Staff'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_outlined),
            tooltip: 'Invite Staff',
            onPressed: () => _showInviteSheet(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            AppErrorBanner(message: state.errorMessage!),
          Expanded(
            child: state.isLoading && state.members.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary))
                : state.members.isEmpty
                    ? _EmptyState(
                        onInvite: () => _showInviteSheet(context, ref))
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () =>
                            ref.read(staffControllerProvider.notifier).load(),
                        child: ListView.separated(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(Spacing.base),
                          itemCount: state.members.length + (state.hasMore ? 1 : 0),
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: Spacing.sm),
                          itemBuilder: (_, i) {
                            if (i == state.members.length) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(
                                    vertical: Spacing.base),
                                child: Center(
                                  child: CircularProgressIndicator(
                                      color: AppColors.primary, strokeWidth: 2),
                                ),
                              );
                            }
                            return _StaffCard(
                              member: state.members[i],
                              onToggleActive: (activate) => ref
                                  .read(staffControllerProvider.notifier)
                                  .toggleActive(state.members[i].id, activate),
                              onRemove: () => _confirmRemove(
                                  context, ref, state.members[i]),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  void _showInviteSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _InviteSheet(),
    );
  }

  void _confirmRemove(BuildContext context, WidgetRef ref, StaffMember member) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Staff'),
        content: Text(
            'Remove ${member.displayName} from your team? They will no longer be able to log in.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(staffControllerProvider.notifier).remove(member.id);
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onInvite});
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline_rounded,
                size: 56, color: c.textMuted),
            const SizedBox(height: Spacing.base),
            const Text('No staff members', style: AppTextStyles.sectionHead),
            const SizedBox(height: Spacing.xs),
            const Text(
              'Invite team members to help manage your store.',
              style: AppTextStyles.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Spacing.lg),
            FilledButton.icon(
              onPressed: onInvite,
              icon: const Icon(Icons.person_add_outlined, size: 18),
              label: const Text('Invite Staff'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Staff card ─────────────────────────────────────────────────────────────────

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.member,
    required this.onToggleActive,
    required this.onRemove,
  });

  final StaffMember member;
  final void Function(bool) onToggleActive;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: c.brandMuted,
            child: Text(
              member.displayName.isNotEmpty
                  ? member.displayName[0].toUpperCase()
                  : '?',
              style: AppTextStyles.body
                  .copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.displayName, style: AppTextStyles.cardTitle),
                const SizedBox(height: 2),
                Text(member.phone,
                    style: AppTextStyles.meta
                        .copyWith(color: c.textSecondary)),
                const SizedBox(height: Spacing.xs),
                Row(
                  children: [
                    _RoleChip(role: member.role),
                    const SizedBox(width: Spacing.xs),
                    _StatusDot(status: member.status),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<_StaffAction>(
            icon: Icon(Icons.more_vert_rounded,
                size: 18, color: c.textMuted),
            onSelected: (action) {
              switch (action) {
                case _StaffAction.activate:
                  onToggleActive(true);
                case _StaffAction.suspend:
                  onToggleActive(false);
                case _StaffAction.remove:
                  onRemove();
              }
            },
            itemBuilder: (_) => [
              if (!member.isActive)
                const PopupMenuItem(
                  value: _StaffAction.activate,
                  child: Text('Activate'),
                ),
              if (member.isActive)
                const PopupMenuItem(
                  value: _StaffAction.suspend,
                  child: Text('Suspend'),
                ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: _StaffAction.remove,
                child: Text('Remove',
                    style: TextStyle(color: AppColors.danger)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _StaffAction { activate, suspend, remove }

// ── Role chip ─────────────────────────────────────────────────────────────────

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.role});
  final StaffRole role;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (role) {
      StaffRole.manager => ('Manager', AppColors.primary),
      StaffRole.cashier => ('Cashier', AppColors.statusConfirmed),
      StaffRole.kitchen => ('Kitchen', AppColors.warning),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withAlpha(26),
        borderRadius: BorderRadius.circular(Spacing.radiusPill),
        border: Border.all(color: color.withAlpha(77)),
      ),
      child: Text(label,
          style: AppTextStyles.eyebrow
              .copyWith(color: color, fontSize: 9)),
    );
  }
}

// ── Status dot ────────────────────────────────────────────────────────────────

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.status});
  final StaffStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      StaffStatus.active  => ('Active', AppColors.success),
      StaffStatus.pending => ('Pending', AppColors.warning),
      StaffStatus.suspended => ('Suspended', AppColors.danger),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label,
            style: AppTextStyles.meta.copyWith(color: color, fontSize: 10)),
      ],
    );
  }
}

// ── Invite sheet ──────────────────────────────────────────────────────────────

class _InviteSheet extends ConsumerStatefulWidget {
  const _InviteSheet();

  @override
  ConsumerState<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends ConsumerState<_InviteSheet> {
  final _formKey = GlobalKey<FormState>();
  final _phoneCt = TextEditingController();
  final _nameCt = TextEditingController();
  final _passCt = TextEditingController();
  StaffRole _role = StaffRole.cashier;
  bool _obscure = true;
  bool _saving = false;

  @override
  void dispose() {
    _phoneCt.dispose();
    _nameCt.dispose();
    _passCt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: context.appColors.card,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(Spacing.radiusLg)),
        ),
        padding: const EdgeInsets.fromLTRB(
            Spacing.lg, Spacing.md, Spacing.lg, Spacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.appColors.border,
                    borderRadius:
                        BorderRadius.circular(Spacing.radiusPill),
                  ),
                ),
              ),
              const SizedBox(height: Spacing.md),
              const Text('Invite Staff Member',
                  style: AppTextStyles.title),
              const SizedBox(height: Spacing.lg),
              TextFormField(
                controller: _nameCt,
                decoration: const InputDecoration(
                  labelText: 'Display Name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: Spacing.md),
              TextFormField(
                controller: _phoneCt,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone_outlined),
                  hintText: '+959...',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  final cleaned = v.trim();
                  if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(cleaned)) {
                    return 'Invalid phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: Spacing.md),
              TextFormField(
                controller: _passCt,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                    onPressed: () =>
                        setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.length < 6) {
                    return 'Minimum 6 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: Spacing.md),
              // ignore: deprecated_member_use
              DropdownButtonFormField<StaffRole>(
                value: _role,
                decoration: const InputDecoration(
                  labelText: 'Role',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                items: const [
                  DropdownMenuItem(
                    value: StaffRole.manager,
                    child: Text('Manager'),
                  ),
                  DropdownMenuItem(
                    value: StaffRole.cashier,
                    child: Text('Cashier'),
                  ),
                  DropdownMenuItem(
                    value: StaffRole.kitchen,
                    child: Text('Kitchen'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _role = v);
                },
              ),
              const SizedBox(height: Spacing.xl),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Invite'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final ok = await ref.read(staffControllerProvider.notifier).invite(
          phone: _phoneCt.text.trim(),
          displayName: _nameCt.text.trim(),
          role: _role,
          password: _passCt.text,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop();
  }
}
