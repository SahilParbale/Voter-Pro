import 'package:flutter/material.dart';

/// Centralised responsive breakpoint helper for mobile & desktop layouts.
class DesktopResponsive {
  final double width;
  const DesktopResponsive(this.width);

  /// Width at which the app switches from Mobile shell to Desktop shell.
  static const double desktopBreakpoint = 900;

  static DesktopResponsive of(BuildContext context) =>
      DesktopResponsive(MediaQuery.sizeOf(context).width);

  static DesktopResponsive layout(BoxConstraints constraints) =>
      DesktopResponsive(constraints.maxWidth);

  static bool isDesktopMode(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopBreakpoint;

  bool get isMobile => width < desktopBreakpoint;
  bool get isDesktop => width >= desktopBreakpoint;

  /// < 1100 px — compact desktop / tablet-landscape
  bool get isCompact => width < 1100;

  /// 1100–1439 px — standard laptop
  bool get isStandard => width >= 1100 && width < 1440;

  /// 1440–1799 px — large laptop / external monitor
  bool get isWide => width >= 1440 && width < 1800;

  /// >= 1800 px — large monitor / 4K
  bool get isXLarge => width >= 1800;

  int get statCardColumns => isMobile ? 2 : (width < 1260 ? 2 : 4);

  int get gridColumns => width < 680 ? 2 : (width < 1040 ? 3 : 4);

  int get detailGridColumns => isCompact ? 1 : (isWide || isXLarge ? 3 : 2);

  double get contentPadding => isMobile ? 16 : (isCompact ? 20 : (isStandard ? 24 : 28));

  double get headerPadding => isCompact ? 16 : 24;

  double get headerHeight => isCompact ? 62 : 68;

  double get formMaxWidth => isMobile ? double.infinity : (isStandard ? 780 : 860);

  double maxDialogWidth(double preferred) =>
      preferred.clamp(320, width * (isCompact ? 0.90 : 0.78));

  EdgeInsets get screenPadding => EdgeInsets.all(contentPadding);
}

class ResponsiveLayout extends StatelessWidget {
  final Widget Function(BuildContext context, DesktopResponsive r) builder;

  const ResponsiveLayout({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) => builder(ctx, DesktopResponsive.of(ctx)),
    );
  }
}
