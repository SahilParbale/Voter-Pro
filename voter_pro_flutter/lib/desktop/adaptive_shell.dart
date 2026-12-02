import 'package:flutter/material.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/desktop/desktop_login_screen.dart';
import 'package:voter_pro_flutter/desktop/desktop_scaffold.dart';
import 'package:voter_pro_flutter/screens/login_screen.dart';
import 'package:voter_pro_flutter/screens/main_shell.dart';

/// Adaptive shell that switches between DesktopScaffold (>= 900px)
/// and Mobile MainShell (< 900px) in a single shared codebase.
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= DesktopResponsive.desktopBreakpoint) {
          return const DesktopScaffold();
        }
        return const MainShell();
      },
    );
  }
}

/// Adaptive login screen that renders the 2-column DesktopLoginScreen
/// on wide screens (>= 900px) and the Mobile LoginScreen on smaller viewports.
class AdaptiveLoginScreen extends StatelessWidget {
  const AdaptiveLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= DesktopResponsive.desktopBreakpoint) {
          return const DesktopLoginScreen();
        }
        return const LoginScreen();
      },
    );
  }
}
