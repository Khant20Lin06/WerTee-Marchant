import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_controller.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/inventory/presentation/screens/inventory_screen.dart';
import '../../features/menu/presentation/screens/menu_screen.dart';
import '../../features/messaging/presentation/screens/messaging_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/orders/presentation/screens/orders_screen.dart';
import '../../features/promotions/presentation/screens/promotions_screen.dart';
import '../../features/reports/presentation/screens/reports_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/availability/presentation/screens/availability_screen.dart';
import '../../features/item_options/presentation/screens/item_options_screen.dart';
import '../../features/variant_combinations/presentation/screens/variant_combinations_screen.dart';
import '../../features/item_options/domain/entities/item_option_group.dart';
import '../../features/menu_categories/presentation/screens/menu_categories_screen.dart';
import '../../features/branches/presentation/screens/branches_screen.dart';
import '../../features/staff/presentation/screens/staff_screen.dart';
import '../../features/store_profile/presentation/screens/store_profile_screen.dart';
import 'route_guards.dart';
import 'route_names.dart';

GoRouter buildAppRouter(Ref ref) {
  final authState = ref.watch(authControllerProvider);
  const guard = AppRouteGuard();

  return GoRouter(
    initialLocation: RouteNames.dashboard,
    redirect: (context, state) => guard.redirect(
      location: state.matchedLocation,
      authState: authState,
    ),
    routes: [
      GoRoute(
        path: RouteNames.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: RouteNames.register,
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path: RouteNames.dashboard,
        builder: (_, __) => const DashboardScreen(),
      ),
      GoRoute(
        path: RouteNames.orders,
        builder: (_, __) => const OrdersScreen(),
      ),
      GoRoute(
        path: RouteNames.menu,
        builder: (_, __) => const MenuScreen(),
      ),
      GoRoute(
        path: RouteNames.inventory,
        builder: (_, __) => const InventoryScreen(),
      ),
      GoRoute(
        path: RouteNames.promotions,
        builder: (_, __) => const PromotionsScreen(),
      ),
      GoRoute(
        path: RouteNames.reports,
        builder: (_, __) => const ReportsScreen(),
      ),
      GoRoute(
        path: RouteNames.messaging,
        builder: (_, __) => const MessagingScreen(),
      ),
      GoRoute(
        path: RouteNames.notifications,
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: RouteNames.settings,
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: RouteNames.storeProfile,
        builder: (_, __) => const StoreProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.menuCategories,
        builder: (_, __) => const MenuCategoriesScreen(),
      ),
      GoRoute(
        path: RouteNames.availability,
        builder: (_, __) => const AvailabilityScreen(),
      ),
      GoRoute(
        path: RouteNames.branches,
        builder: (_, __) => const BranchesScreen(),
      ),
      GoRoute(
        path: RouteNames.staff,
        builder: (_, __) => const StaffScreen(),
      ),
      GoRoute(
        path: RouteNames.itemOptions,
        builder: (_, state) {
          final params = state.uri.queryParameters;
          return ItemOptionsScreen(
            branchId: params['branchId'] ?? '',
            itemId:   params['itemId'] ?? '',
            itemName: params['itemName'] ?? 'Item',
          );
        },
      ),
      GoRoute(
        path: RouteNames.variantCombinations,
        builder: (_, state) {
          final params = state.uri.queryParameters;
          final extra = state.extra as List<ItemOptionGroup>? ?? [];
          return VariantCombinationsScreen(
            branchId:      params['branchId'] ?? '',
            itemId:        params['itemId'] ?? '',
            itemName:      params['itemName'] ?? 'Item',
            variantGroups: extra,
          );
        },
      ),
    ],
  );
}
