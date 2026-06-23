import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/spacing.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/responsive/responsive_scaffold.dart';
import '../../../../app/di/providers.dart';
import '../../../../features/auth/presentation/providers/auth_controller.dart';
import '../../../../shared/providers/branch_provider.dart';
import '../../../../shared/widgets/app_form_field.dart';
import '../../../../shared/widgets/merchant_sidebar.dart';

double? _parseCoord(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

// ── Zone model ────────────────────────────────────────────────────────────────

class BranchZone {
  const BranchZone({
    required this.zoneId,
    required this.code,
    required this.name,
  });
  final String zoneId;
  final String code;
  final String name;

  static BranchZone fromJson(Map<String, dynamic> j) => BranchZone(
        zoneId: j['id'] as String? ?? j['zoneId'] as String? ?? '',
        code: j['code'] as String? ?? '',
        name: j['name'] as String? ?? '',
      );
}

// ── Entity ────────────────────────────────────────────────────────────────────

class BranchDetail {
  const BranchDetail({
    required this.branchId,
    required this.name,
    required this.township,
    required this.status,
    this.contactPhone,
    this.line1,
    this.latitude,
    this.longitude,
    this.zones = const <BranchZone>[],
  });

  final String  branchId;
  final String  name;
  final String  township;
  final String  status;
  final String? contactPhone;
  final String? line1;
  final double? latitude;
  final double? longitude;
  final List<BranchZone> zones;

  bool get isActive => status.toUpperCase() == 'ACTIVE';

  static BranchDetail fromJson(Map<String, dynamic> j) => BranchDetail(
        branchId:     j['id']           as String? ?? '',
        name:         j['name']         as String? ?? '',
        township:     j['township']     as String? ?? '',
        status:       j['status']       as String? ?? '',
        contactPhone: j['contactPhone'] as String?,
        line1:        j['line1']        as String?,
        latitude:     _parseCoord(j['latitude']),
        longitude:    _parseCoord(j['longitude']),
        zones: (j['zones'] as List<dynamic>? ?? <dynamic>[])
            .map((e) => BranchZone.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

// ── Data source ───────────────────────────────────────────────────────────────

class _BranchesDataSource {
  const _BranchesDataSource(this._api);
  final ApiClient _api;

  Future<List<BranchDetail>> listBranches() async {
    final res = await _api.get<dynamic>('/merchant/branches');
    final raw = res.data;
    final List<dynamic> list;
    if (raw is Map<String, dynamic> && raw['data'] is List) {
      list = raw['data'] as List<dynamic>;
    } else if (raw is List<dynamic>) {
      list = raw;
    } else {
      list = [];
    }
    return list
        .map((e) => BranchDetail.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<BranchDetail> createBranch(Map<String, dynamic> body) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/merchant/branches',
      data: body,
    );
    final envelope = res.data ?? {};
    final data = (envelope['data'] as Map<String, dynamic>?) ?? envelope;
    return BranchDetail.fromJson(data);
  }

  Future<BranchDetail> updateBranch(
      String branchId, Map<String, dynamic> body) async {
    final res = await _api.patch<Map<String, dynamic>>(
      '/merchant/branches/$branchId',
      data: body,
    );
    final envelope = res.data ?? {};
    final data = (envelope['data'] as Map<String, dynamic>?) ?? envelope;
    return BranchDetail.fromJson(data);
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────

class _BranchListState {
  const _BranchListState({
    this.branches = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<BranchDetail> branches;
  final bool               isLoading;
  final String?            errorMessage;

  _BranchListState copyWith({
    List<BranchDetail>? branches,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) =>
      _BranchListState(
        branches:     branches     ?? this.branches,
        isLoading:    isLoading    ?? this.isLoading,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

class _BranchListNotifier extends StateNotifier<_BranchListState> {
  _BranchListNotifier(this._ds, this._ref) : super(const _BranchListState()) {
    _ref.listen(
      authControllerProvider,
      (_, next) {
        if (next.status == AuthStatus.authenticated) {
          load();
        } else if (next.status == AuthStatus.unauthenticated) {
          state = const _BranchListState();
        }
      },
      fireImmediately: true,
    );
  }

  final _BranchesDataSource _ds;
  final Ref _ref;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await _ds.listBranches();
      state = state.copyWith(branches: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(
          isLoading: false, errorMessage: mapError(e).message);
    }
  }

  Future<bool> createBranch(Map<String, dynamic> body) async {
    try {
      final created = await _ds.createBranch(body);
      state = state.copyWith(branches: [...state.branches, created]);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
      return false;
    }
  }

  Future<bool> updateBranch(String branchId, Map<String, dynamic> body) async {
    try {
      final updated = await _ds.updateBranch(branchId, body);
      state = state.copyWith(
        branches: state.branches
            .map((b) => b.branchId == branchId ? updated : b)
            .toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: mapError(e).message);
      return false;
    }
  }
}

final _branchesDataSourceProvider = Provider<_BranchesDataSource>(
  (ref) => _BranchesDataSource(ref.watch(apiClientProvider)),
);

final _branchListProvider =
    StateNotifierProvider<_BranchListNotifier, _BranchListState>(
  (ref) => _BranchListNotifier(ref.watch(_branchesDataSourceProvider), ref),
);

// ── Zones data source & providers ────────────────────────────────────────────

class _ZonesDataSource {
  const _ZonesDataSource(this._api);
  final ApiClient _api;

  Future<List<BranchZone>> listActive() async {
    final res = await _api.get<dynamic>('/merchant/zones/active');
    final raw = res.data;
    final List<dynamic> list;
    if (raw is Map<String, dynamic> && raw['data'] is List) {
      list = raw['data'] as List<dynamic>;
    } else if (raw is List<dynamic>) {
      list = raw;
    } else {
      list = [];
    }
    return list
        .map((e) => BranchZone.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

final _zonesDataSourceProvider = Provider<_ZonesDataSource>(
  (ref) => _ZonesDataSource(ref.watch(apiClientProvider)),
);

final _availableZonesProvider = FutureProvider<List<BranchZone>>((ref) {
  return ref.watch(_zonesDataSourceProvider).listActive();
});

// ── Screen ────────────────────────────────────────────────────────────────────

class BranchesScreen extends ConsumerWidget {
  const BranchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state    = ref.watch(_branchListProvider);
    final notifier = ref.read(_branchListProvider.notifier);

    return ResponsiveScaffold(
      title: 'Branches',
      sidebar: const MerchantSidebar(),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.cardWhite,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Branch'),
        onPressed: () => _showSheet(context, ref, null),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: notifier.load,
        child: state.isLoading && state.branches.isEmpty
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary))
            : state.errorMessage != null && state.branches.isEmpty
                ? _ErrorState(
                    message: state.errorMessage!,
                    onRetry: notifier.load,
                  )
                : state.branches.isEmpty
                ? _EmptyState(onAdd: () => _showSheet(context, ref, null))
                : ListView.separated(
                    padding: const EdgeInsets.all(Spacing.base),
                    itemCount: state.branches.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: Spacing.sm),
                    itemBuilder: (_, i) => _BranchTile(
                      branch: state.branches[i],
                      onEdit: () =>
                          _showSheet(context, ref, state.branches[i]),
                    ),
                  ),
      ),
    );
  }

  void _showSheet(BuildContext context, WidgetRef ref, BranchDetail? branch) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BranchSheet(existing: branch, ref: ref),
    );
  }
}

// ── Branch tile ───────────────────────────────────────────────────────────────

class _BranchTile extends StatelessWidget {
  const _BranchTile({required this.branch, required this.onEdit});
  final BranchDetail branch;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final isActive = branch.isActive;
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(Spacing.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.primary.withAlpha(20)
                : AppColors.surface2,
            borderRadius: BorderRadius.circular(Spacing.radiusSm),
          ),
          child: Icon(
            Icons.store_outlined,
            size: 20,
            color: isActive ? AppColors.primary : AppColors.textMuted,
          ),
        ),
        const SizedBox(width: Spacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(branch.name,
                      style: AppTextStyles.cardTitle,
                      overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: Spacing.xs),
                _StatusBadge(active: isActive),
              ]),
              const SizedBox(height: 2),
              Text(branch.township,
                  style: AppTextStyles.meta
                      .copyWith(color: AppColors.textMuted)),
              if (branch.line1 != null) ...[
                const SizedBox(height: 1),
                Text(branch.line1!,
                    style: AppTextStyles.meta
                        .copyWith(color: AppColors.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
              if (branch.contactPhone != null) ...[
                const SizedBox(height: 2),
                Row(children: [
                  const Icon(Icons.phone_outlined,
                      size: 11, color: AppColors.textMuted),
                  const SizedBox(width: 3),
                  Text(branch.contactPhone!,
                      style: AppTextStyles.meta
                          .copyWith(color: AppColors.textMuted)),
                ]),
              ],
              if (branch.zones.isNotEmpty) ...[
                const SizedBox(height: 2),
                Row(children: [
                  const Icon(Icons.location_on_outlined,
                      size: 11, color: AppColors.textMuted),
                  const SizedBox(width: 3),
                  Expanded(
                    child: Text(
                      branch.zones.map((z) => z.name).join(', '),
                      style: AppTextStyles.meta
                          .copyWith(color: AppColors.textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ]),
              ],
            ],
          ),
        ),
        IconButton(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined,
              size: 18, color: AppColors.textSecondary),
          tooltip: 'Edit branch',
        ),
      ]),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: 2),
        decoration: BoxDecoration(
          color: active
              ? AppColors.success.withAlpha(25)
              : AppColors.surface2,
          borderRadius: BorderRadius.circular(Spacing.radiusPill),
        ),
        child: Text(
          active ? 'Active' : 'Inactive',
          style: AppTextStyles.eyebrow.copyWith(
            fontSize: 9,
            color: active ? AppColors.success : AppColors.textMuted,
          ),
        ),
      );
}

// ── Add / Edit bottom sheet ───────────────────────────────────────────────────

class _BranchSheet extends ConsumerStatefulWidget {
  const _BranchSheet({this.existing, required this.ref});
  final BranchDetail? existing;
  final WidgetRef ref;

  @override
  ConsumerState<_BranchSheet> createState() => _BranchSheetState();
}

class _BranchSheetState extends ConsumerState<_BranchSheet> {
  final _formKey    = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _township;
  late final TextEditingController _line1;
  late final TextEditingController _phone;
  late final TextEditingController _lat;
  late final TextEditingController _lng;
  bool _isActive     = true;
  bool _isSaving     = false;
  String? _error;
  Set<String> _selectedZoneIds = {};

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    _name     = TextEditingController(text: b?.name ?? '');
    _township = TextEditingController(text: b?.township ?? '');
    _line1    = TextEditingController(text: b?.line1 ?? '');
    _phone    = TextEditingController(text: b?.contactPhone ?? '');
    _lat      = TextEditingController(
        text: b?.latitude?.toStringAsFixed(6) ?? '');
    _lng      = TextEditingController(
        text: b?.longitude?.toStringAsFixed(6) ?? '');
    _isActive = b?.isActive ?? true;
    _selectedZoneIds =
        widget.existing?.zones.map((z) => z.zoneId).toSet() ?? {};
  }

  @override
  void dispose() {
    _name.dispose();
    _township.dispose();
    _line1.dispose();
    _phone.dispose();
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isSaving = true; _error = null; });

    final body = <String, dynamic>{
      'name':     _name.text.trim(),
      'township': _township.text.trim(),
      if (_line1.text.trim().isNotEmpty) 'line1':        _line1.text.trim(),
      if (_phone.text.trim().isNotEmpty) 'contactPhone': _phone.text.trim(),
      if (_lat.text.trim().isNotEmpty)
        'latitude':  double.tryParse(_lat.text.trim()),
      if (_lng.text.trim().isNotEmpty)
        'longitude': double.tryParse(_lng.text.trim()),
      'status': _isActive ? 'ACTIVE' : 'INACTIVE',
      'zoneIds': _selectedZoneIds.toList(),
    };

    final notifier = ref.read(_branchListProvider.notifier);
    final ok = _isEdit
        ? await notifier.updateBranch(widget.existing!.branchId, body)
        : await notifier.createBranch(body);

    if (!mounted) return;
    if (ok) {
      // also refresh the sidebar branch selector
      ref.read(branchSelectorProvider.notifier).load();
      Navigator.of(context).pop();
    } else {
      setState(() {
        _isSaving = false;
        _error = ref.read(_branchListProvider).errorMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(Spacing.radiusLg)),
        ),
        child: Form(
          key: _formKey,
          child: Column(children: [
            // Handle
            Padding(
              padding: const EdgeInsets.only(top: Spacing.sm),
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  Spacing.base, Spacing.md, Spacing.sm, Spacing.sm),
              child: Row(children: [
                Expanded(
                  child: Text(
                    _isEdit ? 'Edit Branch' : 'Add Branch',
                    style: AppTextStyles.sectionHead,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded,
                      color: AppColors.textMuted),
                ),
              ]),
            ),
            const Divider(height: 1, color: AppColors.border),

            // Body
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(
                    Spacing.base, Spacing.base, Spacing.base, Spacing.xl),
                children: [
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(Spacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.dangerBg,
                        borderRadius:
                            BorderRadius.circular(Spacing.radiusSm),
                        border: Border.all(
                            color: AppColors.danger.withAlpha(80)),
                      ),
                      child: Text(_error!,
                          style: AppTextStyles.caption
                              .copyWith(color: AppColors.danger)),
                    ),
                    const SizedBox(height: Spacing.md),
                  ],

                  // Name
                  const AppFieldLabel('Branch name *'),
                  AppFormField(
                    controller: _name,
                    hint: 'e.g. Downtown Branch',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Name is required'
                        : null,
                  ),
                  const SizedBox(height: Spacing.md),

                  // Township
                  const AppFieldLabel('Township *'),
                  AppFormField(
                    controller: _township,
                    hint: 'e.g. Botahtaung',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Township is required'
                        : null,
                  ),
                  const SizedBox(height: Spacing.md),

                  // Address line 1
                  const AppFieldLabel('Address line 1'),
                  AppFormField(
                    controller: _line1,
                    hint: 'No. 10, Merchant Street',
                  ),
                  const SizedBox(height: Spacing.md),

                  // Contact phone
                  const AppFieldLabel('Contact phone'),
                  AppFormField(
                    controller: _phone,
                    hint: '09xxxxxxxx',
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: Spacing.md),

                  // Lat / Lng row
                  Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppFieldLabel('Latitude'),
                          AppFormField(
                            controller: _lat,
                            hint: '16.7792',
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true, signed: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                  RegExp(r'^-?\d*\.?\d*')),
                            ],
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return null;
                              if (double.tryParse(v.trim()) == null) {
                                return 'Invalid number';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Spacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppFieldLabel('Longitude'),
                          AppFormField(
                            controller: _lng,
                            hint: '96.1735',
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true, signed: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                  RegExp(r'^-?\d*\.?\d*')),
                            ],
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return null;
                              if (double.tryParse(v.trim()) == null) {
                                return 'Invalid number';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: Spacing.md),

                  // Status toggle
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: Spacing.md, vertical: Spacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.surface1,
                      borderRadius: BorderRadius.circular(Spacing.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(children: [
                      const Icon(Icons.toggle_on_outlined,
                          size: 18, color: AppColors.textSecondary),
                      const SizedBox(width: Spacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Branch Active',
                                style: AppTextStyles.cardTitle),
                            Text('Inactive branches won\'t receive orders',
                                style: AppTextStyles.meta
                                    .copyWith(color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      Switch(
                        value: _isActive,
                        activeThumbColor: AppColors.primary,
                        activeTrackColor: AppColors.primary.withAlpha(80),
                        onChanged: (v) => setState(() => _isActive = v),
                      ),
                    ]),
                  ),
                  const SizedBox(height: Spacing.md),

                  // Delivery Zones picker
                  const AppFieldLabel('Delivery Zones'),
                  Consumer(
                    builder: (context, ref, _) {
                      final zonesAsync = ref.watch(_availableZonesProvider);
                      return zonesAsync.when(
                        loading: () => const Padding(
                          padding: EdgeInsets.symmetric(vertical: Spacing.sm),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                        error: (_, __) => Text(
                          'Could not load zones',
                          style: AppTextStyles.meta
                              .copyWith(color: AppColors.danger),
                        ),
                        data: (zones) {
                          if (zones.isEmpty) {
                            return Text(
                              'No active zones available',
                              style: AppTextStyles.meta
                                  .copyWith(color: AppColors.textMuted),
                            );
                          }
                          return Wrap(
                            spacing: Spacing.xs,
                            runSpacing: Spacing.xs,
                            children: zones.map((zone) {
                              final selected =
                                  _selectedZoneIds.contains(zone.zoneId);
                              return GestureDetector(
                                onTap: () => setState(() {
                                  if (selected) {
                                    _selectedZoneIds.remove(zone.zoneId);
                                  } else {
                                    _selectedZoneIds.add(zone.zoneId);
                                  }
                                }),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: Spacing.md,
                                    vertical: Spacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primary.withAlpha(20)
                                        : AppColors.surface1,
                                    borderRadius: BorderRadius.circular(
                                      Spacing.radiusPill,
                                    ),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.border,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (selected) ...[
                                        const Icon(
                                          Icons.check_rounded,
                                          size: 12,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 4),
                                      ],
                                      Text(
                                        zone.name,
                                        style:
                                            AppTextStyles.caption.copyWith(
                                          color: selected
                                              ? AppColors.primary
                                              : AppColors.textSecondary,
                                          fontWeight: selected
                                              ? FontWeight.w600
                                              : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: Spacing.xl),

                  // Save button
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                            vertical: Spacing.md),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(Spacing.radiusMd),
                        ),
                      ),
                      onPressed: _isSaving ? null : _submit,
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              _isEdit ? 'Save Changes' : 'Create Branch',
                              style: AppTextStyles.buttonLabel,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── Error state ───────────────────────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.xl),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.dangerBg,
                borderRadius: BorderRadius.circular(Spacing.radiusLg),
              ),
              child: const Icon(Icons.error_outline_rounded,
                  size: 32, color: AppColors.danger),
            ),
            const SizedBox(height: Spacing.md),
            const Text('Failed to load branches',
                style: AppTextStyles.sectionHead),
            const SizedBox(height: Spacing.xs),
            Text(
              message,
              style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Spacing.base),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Spacing.radiusMd),
                ),
              ),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ]),
        ),
      );
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.xl),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(Spacing.radiusLg),
              ),
              child: const Icon(Icons.store_outlined,
                  size: 32, color: AppColors.primary),
            ),
            const SizedBox(height: Spacing.md),
            const Text('No branches yet', style: AppTextStyles.sectionHead),
            const SizedBox(height: Spacing.xs),
            Text(
              'Add your first branch to start receiving orders.',
              style:
                  AppTextStyles.body.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Spacing.base),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Spacing.radiusMd),
                ),
              ),
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Branch'),
            ),
          ]),
        ),
      );
}
