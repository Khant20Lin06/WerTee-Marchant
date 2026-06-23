import 'package:flutter/material.dart';

import 'breakpoints.dart';
import 'device_type.dart';

class AdaptiveLayout extends StatelessWidget {
  const AdaptiveLayout({
    required this.phone,
    this.tablet,
    this.desktop,
    super.key,
  });

  final Widget phone;
  final Widget? tablet;
  final Widget? desktop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final deviceType = Breakpoints.resolve(constraints.maxWidth);
        switch (deviceType) {
          case DeviceType.desktop:
            return desktop ?? tablet ?? phone;
          case DeviceType.tablet:
            return tablet ?? phone;
          case DeviceType.phone:
            return phone;
        }
      },
    );
  }
}
