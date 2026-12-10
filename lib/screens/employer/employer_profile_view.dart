import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/job.dart';
import '../../widgets/cards.dart';
import '../../widgets/ui.dart';
import '../chat/chat_screen.dart';
import '../maid/job_detail.dart';

/// How a maid sees an employer: household details and their other open jobs.
class EmployerProfileView extends StatelessWidget {
  const EmployerProfileView({super.key, required this.employerId});

  final String employerId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final employer = state.userById(employerId);
    if (employer == null) {
      return const Scaffold(
        body: EmptyState(
          icon: Icons.person_off_rounded,
          title: 'Profile unavailable',
          message: 'This employer is no longer registered.',
        ),
      );
    }

    final openJobs = state
        .jobsByEmployer(employerId)
        .where((j) => j.status == JobStatus.open)
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          TealHeader(
            padding: const EdgeInsets.fromLTRB(8, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: Colors.white,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      AppAvatar(user: employer, size: 64, border: true),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              employer.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              employer.householdType.isEmpty
                                  ? employer.city
                                  : '${employer.householdType} · ${employer.city}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            RatingRow(
                              rating: employer.rating,
                              reviewCount: employer.reviewCount,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (employer.bio.isNotEmpty) ...[
            const SectionHeader(title: 'About the household'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                employer.bio,
                style: const TextStyle(
                  fontSize: 14.5,
                  height: 1.55,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
          SectionHeader(
            title: 'Open jobs from this employer (${openJobs.length})',
            actionLabel: '',
          ),
          if (openJobs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'No open jobs right now.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else
            for (final job in openJobs)
              JobListCard(
                job: job,
                employer: employer,
                saved: state.isSaved(job.id),
                onToggleSave: () => state.toggleSaved(job.id),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => JobDetailScreen(jobId: job.id),
                  ),
                ),
              ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: ElevatedButton.icon(
            onPressed: () {
              final conv = state.conversationWith(employerId);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChatScreen(conversationId: conv.id),
                ),
              );
            },
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 19),
            label: const Text('MESSAGE EMPLOYER'),
          ),
        ),
      ),
    );
  }
}
