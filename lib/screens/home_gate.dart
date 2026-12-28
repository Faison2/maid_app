import 'package:flutter/material.dart';

import '../data/app_state.dart';
import 'employer/employer_shell.dart';
import 'welcome/role_select.dart';
import 'maid/maid_shell.dart';

/// Sends the signed-in user to the right side of the marketplace.
class HomeGate extends StatelessWidget {
  const HomeGate({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.currentUser;
    if (user == null) return const RoleSelectScreen();
    return user.isMaid ? const MaidShell() : const EmployerShell();
  }
}
