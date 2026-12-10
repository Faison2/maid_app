import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../widgets/cards.dart';
import '../../widgets/ui.dart';
import 'job_detail.dart';
import 'job_search.dart';

/// Jobs the maid bookmarked for later.
class SavedJobsScreen extends StatelessWidget {
  const SavedJobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final saved = state.savedJobs;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TealHeader(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saved jobs',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  saved.isEmpty
                      ? 'Tap the bookmark on any job to keep it here'
                      : '${saved.length} job${saved.length == 1 ? '' : 's'} saved',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          Expanded(
            child: saved.isEmpty
                ? EmptyState(
                    icon: Icons.bookmark_border_rounded,
                    title: 'Nothing saved yet',
                    message:
                        'Bookmark jobs while you browse so you can come back and apply later.',
                    actionLabel: 'Browse jobs',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const JobSearchScreen(),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 16, bottom: 100),
                    itemCount: saved.length,
                    itemBuilder: (context, i) {
                      final job = saved[i];
                      return JobListCard(
                        job: job,
                        employer: state.userById(job.employerId),
                        saved: true,
                        onToggleSave: () => state.toggleSaved(job.id),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => JobDetailScreen(jobId: job.id),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
