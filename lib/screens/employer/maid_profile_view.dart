import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/application.dart';
import '../../models/job.dart';
import '../../widgets/cards.dart';
import '../../widgets/ui.dart';
import '../chat/chat_screen.dart';

/// How an employer sees a maid: full profile, with hire and invite actions.
class MaidProfileView extends StatelessWidget {
  const MaidProfileView({super.key, required this.maidId, this.applicationId});

  final String maidId;

  /// Set when opened from an applicant list, enabling hire / decline.
  final String? applicationId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final maid = state.userById(maidId);
    if (maid == null) {
      return const Scaffold(
        body: EmptyState(
          icon: Icons.person_off_rounded,
          title: 'Profile unavailable',
          message: 'This maid is no longer registered.',
        ),
      );
    }

    JobApplication? application;
    if (applicationId != null) {
      for (final a in state.applicationsForMaid(maidId)) {
        if (a.id == applicationId) application = a;
      }
    }
    final job = application == null ? null : state.jobById(application.jobId);

    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 120),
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
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      AppAvatar(user: maid, size: 68, border: true),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    maid.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (maid.verified) ...[
                                  const SizedBox(width: 5),
                                  const Icon(
                                    Icons.verified_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${maid.experienceLabel} · ${maid.city}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Row(
                              children: [
                                RatingRow(
                                  rating: maid.rating,
                                  reviewCount: maid.reviewCount,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 12),
                                if (maid.hourlyRate > 0)
                                  Text(
                                    '\$${maid.hourlyRate.toStringAsFixed(0)}/hr',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                              ],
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
          if (application != null && job != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Applied to ${job.title}',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        StatusChip(status: application.status),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      application.message,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (maid.bio.isNotEmpty) ...[
            const SectionHeader(title: 'About'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                maid.bio,
                style: const TextStyle(
                  fontSize: 14.5,
                  height: 1.55,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
          if (maid.skills.isNotEmpty) ...[
            const SectionHeader(title: 'Skills'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final s in maid.skills) Pill(label: s)],
              ),
            ),
          ],
          if (maid.availability.isNotEmpty) ...[
            const SectionHeader(title: 'Availability'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in maid.availability)
                    Pill(
                      label: d,
                      icon: Icons.event_available_rounded,
                      color: AppColors.primary,
                      background: AppColors.primary.withValues(alpha: 0.1),
                    ),
                ],
              ),
            ),
          ],
          if (maid.languages.isNotEmpty) ...[
            const SectionHeader(title: 'Languages'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final l in maid.languages) Pill(label: l)],
              ),
            ),
          ],
          const SectionHeader(title: 'Track record'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    value: '${maid.completedJobs}',
                    label: 'Jobs completed',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStat(
                    value: '${maid.experienceYears}y',
                    label: 'Experience',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStat(
                    value: maid.rating > 0
                        ? maid.rating.toStringAsFixed(1)
                        : '—',
                    label: 'Rating',
                  ),
                ),
              ],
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
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final conv = state.conversationWith(maid.id);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(conversationId: conv.id),
                      ),
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: const Text('Message'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child:
                    application != null &&
                        application.status != ApplicationStatus.hired
                    ? ElevatedButton(
                        onPressed: () {
                          state.setApplicationStatus(
                            application!,
                            ApplicationStatus.hired,
                          );
                          showAppSnack(
                            context,
                            '${maid.name} hired.',
                            success: true,
                          );
                        },
                        child: const Text('HIRE'),
                      )
                    : ElevatedButton(
                        onPressed: () => _inviteToJob(context, state, maid.id),
                        child: const Text('INVITE TO A JOB'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Picks one of the employer's open jobs and sends the maid an invitation.
  Future<void> _inviteToJob(
    BuildContext context,
    AppState state,
    String maidId,
  ) async {
    final openJobs = state
        .jobsByEmployer(state.me.id)
        .where((j) => j.status == JobStatus.open)
        .toList();

    if (openJobs.isEmpty) {
      showAppSnack(
        context,
        'Post a job first, then you can invite maids to it.',
      );
      return;
    }

    final job = await showModalBottomSheet<Job>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text(
                'Invite to which job?',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ),
            for (final job in openJobs)
              ListTile(
                leading: SizedBox(
                  width: 42,
                  height: 42,
                  child: CategoryArt(
                    category: job.category,
                    radius: 12,
                    iconSize: 34,
                  ),
                ),
                title: Text(
                  job.title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text('${job.payLabel} · ${job.schedule}'),
                onTap: () => Navigator.of(sheetContext).pop(job),
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );

    if (job == null || !context.mounted) return;
    final conv = state.conversationWith(maidId, jobId: job.id);
    state.sendMessage(
      conv,
      'Hi! I would like to invite you to apply for "${job.title}" '
      '(${job.payLabel}, ${job.schedule}). Are you available?',
    );
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(conversationId: conv.id)),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
