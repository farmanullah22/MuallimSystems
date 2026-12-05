import 'package:flutter/widgets.dart';

/// Shared responsive breakpoints so every screen adapts the same way.
class AppBreakpoints {
  AppBreakpoints._();

  /// Below this the product behaves like a phone (bottom navigation).
  static const double tablet = 820;

  /// From here we switch to the full desktop sidebar.
  static const double desktop = 1180;

  /// Maximum width of the primary content column on large displays.
  static const double maxContentWidth = 1320;

  /// Maximum width for focused, reading-oriented screens (auth, forms, notifications).
  static const double maxNarrowWidth = 760;
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;

  bool get isCompact => screenWidth < AppBreakpoints.tablet;
  bool get isTabletUp => screenWidth >= AppBreakpoints.tablet;
  bool get isDesktopUp => screenWidth >= AppBreakpoints.desktop;

  /// Consistent horizontal gutter for page content.
  double get pageGutter => isDesktopUp ? 40 : isTabletUp ? 32 : 20;

  EdgeInsets get pagePadding => EdgeInsets.symmetric(horizontal: pageGutter);
}
