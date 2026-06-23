import '../../features/auth/presentation/providers/auth_controller.dart';
import 'route_names.dart';

class AppRouteGuard {
  const AppRouteGuard();

  String? redirect({
    required String location,
    required AuthState authState,
  }) {
    if (authState.status == AuthStatus.unknown) return null;

    final loggedIn  = authState.status == AuthStatus.authenticated;
    final isPublic  = location == RouteNames.login ||
                      location == RouteNames.register;

    if (!loggedIn && !isPublic) return RouteNames.login;
    if (loggedIn  && isPublic)  return RouteNames.dashboard;
    return null;
  }
}
