import 'app_flavors.dart';

class Env {
  const Env({
    required this.flavor,
    required this.apiBaseUrl,
    required this.wsBaseUrl,
    required this.enableDebugLogs,
  });

  factory Env.fromFlavor(AppFlavor flavor) {
    switch (flavor) {
      case AppFlavor.dev:
        return const Env(
          flavor: AppFlavor.dev,
          // Android emulator → 10.0.2.2:3000
          // Physical device on same LAN → 172.26.5.106:3000
          apiBaseUrl: 'http://10.0.2.2:3000/api/v1',
          wsBaseUrl: 'http://10.0.2.2:3000',
          enableDebugLogs: true,
        );
      case AppFlavor.staging:
        return const Env(
          flavor: AppFlavor.staging,
          apiBaseUrl: 'https://staging-api.example.com',
          wsBaseUrl: 'https://staging-api.example.com',
          enableDebugLogs: true,
        );
      case AppFlavor.prod:
        return const Env(
          flavor: AppFlavor.prod,
          apiBaseUrl: 'https://api.example.com',
          wsBaseUrl: 'https://api.example.com',
          enableDebugLogs: false,
        );
    }
  }

  // Legacy helper used by bootstrap.dart
  factory Env.fromName(String name) {
    switch (name) {
      case 'staging':
        return Env.fromFlavor(AppFlavor.staging);
      case 'prod':
        return Env.fromFlavor(AppFlavor.prod);
      default:
        return Env.fromFlavor(AppFlavor.dev);
    }
  }

  final AppFlavor flavor;
  final String apiBaseUrl;
  final String wsBaseUrl;
  final bool enableDebugLogs;
}
