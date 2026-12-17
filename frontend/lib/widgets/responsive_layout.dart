import 'package:flutter/material.dart';
import '../theme/app_spacing.dart';

/// Utilidades de diseño responsivo para adaptar móvil (390×844) y tablet
/// en orientación vertical u horizontal sin duplicar lógica.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.mobile,
    required this.tablet,
    this.breakpoint = AppSpacing.tabletBreakpoint,
  });

  final WidgetBuilder mobile;
  final WidgetBuilder tablet;
  final double breakpoint;

  static bool isTablet(BuildContext context,
      {double breakpoint = AppSpacing.tabletBreakpoint}) {
    return MediaQuery.sizeOf(context).width >= breakpoint;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          return tablet(context);
        }
        return mobile(context);
      },
    );
  }
}

/// Contenedor centrado con ancho máximo legible para formularios y pantallas
/// de columna única en tablet.
class ResponsiveContentContainer extends StatelessWidget {
  const ResponsiveContentContainer({
    super.key,
    required this.child,
    this.maxWidth = 840,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
