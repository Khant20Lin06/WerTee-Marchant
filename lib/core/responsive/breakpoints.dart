import 'device_type.dart';

class Breakpoints {
  const Breakpoints._();

  static const tablet = 768.0;
  static const desktop = 1200.0;

  static DeviceType resolve(double width) {
    if (width >= desktop) {
      return DeviceType.desktop;
    }
    if (width >= tablet) {
      return DeviceType.tablet;
    }
    return DeviceType.phone;
  }
}
