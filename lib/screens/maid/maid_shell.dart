import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../widgets/ui.dart';
import '../chat/conversations.dart';
import 'maid_applications.dart';
import 'maid_home.dart';
import 'maid_profile.dart';
import 'saved_jobs.dart';

/// Bottom-tab container for everything a maid does.
class MaidShell extends StatefulWidget {
  const MaidShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MaidShell> createState() => _MaidShellState();
}

class _MaidShellState extends State<MaidShell> {
  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    // After logging out the store notifies before the route is swapped;
    // bail out so no child tries to read the signed-out user.
    if (state.currentUser == null) return const SizedBox.shrink();

    final pages = [
      MaidHomeScreen(
        onSeeApplications: () => setState(() => _index = 1),
        onOpenProfile: () => setState(() => _index = 4),
      ),
      const MaidApplicationsScreen(),
      const SavedJobsScreen(),
      const ConversationsScreen(),
      const MaidProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onSelect: (i) => setState(() => _index = i),
        items: [
          const BottomNavItem(icon: Icons.home_rounded, label: 'Home'),
          const BottomNavItem(
            icon: Icons.assignment_turned_in_rounded,
            label: 'Applied',
          ),
          const BottomNavItem(icon: Icons.bookmark_rounded, label: 'Saved'),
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
