/// Escala de espaciado, radios y dimensiones táctiles mínimas de FMS.
class AppSpacing {
  AppSpacing._();

  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;

  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusPill = 999.0;

  /// Tamaño mínimo recomendado por accesibilidad táctil (48 x 48 dp).
  static const double minTouchTarget = 48.0;

  /// Breakpoint para adaptar vistas de móvil a tablet.
  static const double tabletBreakpoint = 720.0;
  static const double wideTabletBreakpoint = 1024.0;
}
