import 'package:flutter/material.dart';

import '../data/app_state.dart';
import 'employer/employer_shell.dart';
import 'login/login.dart';
import 'maid/maid_shell.dart';

/// Sends the signed-in user to the right side of the marketplace.
class HomeGate extends StatelessWidget {
  const HomeGate({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.currentUser;
    if (user == null) return const LoginScreen();
    return user.isMaid ? const MaidShell() : const EmployerShell();
  }
}
