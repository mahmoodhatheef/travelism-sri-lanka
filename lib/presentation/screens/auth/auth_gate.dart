import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../widgets/state_views.dart';
import '../shell/main_shell.dart';
import 'login_screen.dart';

/// Decides what to show based on sign-in state.
///
/// Because it WATCHES [AuthProvider], signing in automatically shows the
/// main app, and signing out automatically shows the Login screen.
/// No screen has to navigate manually after login or logout.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.watch<AuthProvider>().status;

    switch (status) {
      case AuthStatus.unknown:
        return const Scaffold(
            body: LoadingView(message: 'Checking your account...'));
      case AuthStatus.authenticated:
        return const MainShell();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
    }
  }
}
