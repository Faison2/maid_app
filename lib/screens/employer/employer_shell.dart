import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../widgets/ui.dart';
import '../chat/conversations.dart';
import 'browse_maids.dart';
import 'employer_home.dart';
import 'employer_jobs.dart';
import 'employer_profile.dart';

/// Bottom-tab container for everything an employer does.
class EmployerShell extends StatefulWidget {
  const EmployerShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<EmployerShell> createState() => _EmployerShellState();
}

class _EmployerShellState extends State<EmployerShell> {
  late int _index = widget.initialIndex;

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    // After logging out the store notifies before the route is swapped;
    // bail out so no child tries to read the signed-out user.
    if (state.currentUser == null) return const SizedBox.shrink();

    final pages = [
      EmployerHomeScreen(
        onSeeJobs: () => _goTo(1),
        onFindMaids: () => _goTo(2),
      ),
      const EmployerJobsScreen(),
      const BrowseMaidsScreen(),
      const ConversationsScreen(),
      const EmployerProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onSelect: _goTo,
        items: [
          const BottomNavItem(icon: Icons.home_rounded, label: 'Home'),
          const BottomNavItem(icon: Icons.work_rounded, label: 'My jobs'),
          const BottomNavItem(icon: Icons.groups_rounded, label: 'Maids'),
          BottomNavItem(
            icon: Icons.chat_bubble_rounded,
            label: 'Chats',
            badgeCount: state.unreadCount,
          ),
          const BottomNavItem(icon: Icons.person_rounded, label: 'Profile'),
        ],
      ),
    );
  }
}
