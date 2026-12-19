import 'package:flutter/material.dart';

/// Breakpoints and helpers for responsive layouts.
///
/// Usage:
///   Responsive.isMobile(context)   → phone portrait (< 600 dp)
///   Responsive.isTablet(context)   → tablet / phone landscape (600–1023 dp)
///   Responsive.isDesktop(context)  → large tablet / desktop (≥ 1024 dp)
///
/// For values:
///   Responsive.value(context, mobile: 16, tablet: 24, desktop: 32)
class Responsive {
  Responsive._();

  static const double _mobileBreakpoint = 600;
  static const double _tabletBreakpoint = 1024;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < _mobileBreakpoint;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= _mobileBreakpoint && w < _tabletBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= _tabletBreakpoint;

  /// Returns [mobile] on phones, [tablet] on tablets, [desktop] on wide screens.
  /// Falls back to [mobile] if [tablet] or [desktop] are omitted.
  static T value<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    if (isDesktop(context)) return desktop ?? tablet ?? mobile;
    if (isTablet(context)) return tablet ?? mobile;
    return mobile;
  }

  /// Horizontal padding that grows with screen width.
  static double horizontalPadding(BuildContext context) =>
      value(context, mobile: 16.0, tablet: 32.0, desktop: 64.0);

  /// Max content width — keeps wide screens readable.
  static double maxContentWidth(BuildContext context) =>
      value(context, mobile: double.infinity, tablet: 720.0, desktop: 960.0);

  /// Number of grid columns for a card grid.
  static int gridColumns(BuildContext context) =>
      value(context, mobile: 1, tablet: 2, desktop: 3);

  /// Font scale factor relative to baseline.
  static double fontScale(BuildContext context) =>
      value(context, mobile: 1.0, tablet: 1.05, desktop: 1.1);
}

/// Wraps [child] in a centred, max-width container so wide screens don't
/// stretch content edge to edge.
class ResponsiveContainer extends StatelessWidget {
  const ResponsiveContainer({
    super.key,
    required this.child,
    this.padding,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final hPad = padding != null
        ? padding!
        : EdgeInsets.symmetric(
            horizontal: Responsive.horizontalPadding(context),
          );
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: Responsive.maxContentWidth(context),
        ),
        child: Padding(
          padding: hPad,
          child: child,
        ),
      ),
    );
  }
}
