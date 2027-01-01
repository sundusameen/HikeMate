import 'package:flutter/material.dart';

class ResponsiveLayout {
  static const double tabletBreakpoint = 720;
  static const double desktopBreakpoint = 1100;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < tabletBreakpoint;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= tabletBreakpoint && w < desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopBreakpoint;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tabletBreakpoint;

  static int gridColumnsFor(
    double width, {
    int tabletColumns = 2,
    int desktopColumns = 3,
  }) {
    if (width >= desktopBreakpoint + 60) return desktopColumns;
    if (width >= tabletBreakpoint) return tabletColumns;
    return 1;
  }
}

/// Centers its child with a clean max width on tablets and laptops
/// while remaining full-width on phones.
class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = 960,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
