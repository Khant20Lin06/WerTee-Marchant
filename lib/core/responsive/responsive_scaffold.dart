import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/route_names.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../../shared/widgets/merchant_bottom_nav.dart';
import '../../shared/widgets/merchant_sidebar.dart';
import 'adaptive_layout.dart';

/// Pass [topBar] for plain AppBar screens.
/// Pass [topBarBuilder] for custom topbars that need the drawer-open callback
/// (e.g. Dashboard's _DashboardTopBar). Builder receives [onMenuTap] so the
/// custom bar can wire the hamburger itself.
class ResponsiveScaffold extends StatelessWidget {
  const ResponsiveScaffold({
    required this.title,
    required this.sidebar,
    required this.body,
    this.topBar,
    this.topBarBuilder,
    this.floatingActionButton,
    super.key,
  });

  final String title;
  final Widget sidebar;
  final Widget body;
  final PreferredSizeWidget? topBar;
  final PreferredSizeWidget Function(VoidCallback onMenuTap)? topBarBuilder;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return AdaptiveLayout(
      phone: _PhoneScaffold(
        title: title,
        topBar: topBar,
        topBarBuilder: topBarBuilder,
        body: body,
        floatingActionButton: floatingActionButton,
      ),
      tablet: Scaffold(
        backgroundColor: AppColors.appBackground,
        floatingActionButton: floatingActionButton,
        body: Row(
          children: [
            const SizedBox(width: 72, child: MerchantSidebar(collapsed: true)),
            Container(width: 1, color: AppColors.border),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  topBar ?? _SimpleTopBar(title: title),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
      ),
      desktop: Scaffold(
        backgroundColor: AppColors.appBackground,
        floatingActionButton: floatingActionButton,
        body: Row(
          children: [
            SizedBox(width: 240, child: sidebar),
            Container(width: 1, color: AppColors.border),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  topBar ?? _SimpleTopBar(title: title),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Phone scaffold with drawer ────────────────────────────────────────────────

class _PhoneScaffold extends StatefulWidget {
  const _PhoneScaffold({
    required this.title,
    required this.body,
    this.topBar,
    this.topBarBuilder,
    this.floatingActionButton,
  });

  final String title;
  final Widget body;
  final PreferredSizeWidget? topBar;
  final PreferredSizeWidget Function(VoidCallback onMenuTap)? topBarBuilder;
  final Widget? floatingActionButton;

  @override
  State<_PhoneScaffold> createState() => _PhoneScaffoldState();
}

class _PhoneScaffoldState extends State<_PhoneScaffold> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  void _openDrawer() => _scaffoldKey.currentState?.openDrawer();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.appBackground,
      appBar: _buildAppBar(context),
      drawer: const Drawer(width: 280, child: MerchantSidebar()),
      body: widget.body,
      bottomNavigationBar: const MerchantBottomNav(),
      floatingActionButton: widget.floatingActionButton,
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    // Custom builder (e.g. DashboardTopBar with its own layout)
    if (widget.topBarBuilder != null) {
      return widget.topBarBuilder!(_openDrawer);
    }
    // Plain AppBar — inject hamburger + shared actions
    if (widget.topBar is AppBar) {
      final bar = widget.topBar! as AppBar;
      return AppBar(
        key: bar.key,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          onPressed: _openDrawer,
        ),
        title: bar.title,
        centerTitle: bar.centerTitle,
        actions: [...?bar.actions, ..._headerActions(context)],
        backgroundColor: bar.backgroundColor ?? AppColors.appBackground,
        elevation: bar.elevation ?? 0,
      );
    }
    // Default title AppBar
    return AppBar(
      title: Text(widget.title),
      centerTitle: true,
      backgroundColor: AppColors.appBackground,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.menu_rounded),
        onPressed: _openDrawer,
      ),
      actions: _headerActions(context),
    );
  }
}

// ── Tablet / desktop top bar ──────────────────────────────────────────────────

class _SimpleTopBar extends StatelessWidget {
  const _SimpleTopBar({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.appBackground,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text(title, style: AppTextStyles.sectionHead),
          const Spacer(),
          ..._headerActions(context),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

// ── Shared header action icons ────────────────────────────────────────────────

List<Widget> _headerActions(BuildContext context) => [
      IconButton(
        icon: const Icon(Icons.notifications_outlined, size: 22),
        color: AppColors.textSecondary,
        tooltip: 'Notifications',
        onPressed: () => context.go(RouteNames.notifications),
      ),
      IconButton(
        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 22),
        color: AppColors.textSecondary,
        tooltip: 'Messages',
        onPressed: () => context.go(RouteNames.messaging),
      ),
    ];
