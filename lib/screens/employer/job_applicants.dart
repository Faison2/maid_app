import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/application.dart';
import '../../models/job.dart';
import '../../widgets/cards.dart';
import '../../widgets/ui.dart';
import '../chat/chat_screen.dart';
import 'maid_profile_view.dart';
import 'post_job.dart';

/// Applicant inbox for one job: shortlist, hire, decline or message.
class JobApplicantsScreen extends StatelessWidget {
  const JobApplicantsScreen({super.key, required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final job = state.jobById(jobId);
    if (job == null) {
      return const Scaffold(
        body: EmptyState(
          icon: Icons.work_off_rounded,
          title: 'Job removed',
          message: 'This post no longer exists.',
        ),
      );
    }

    final applications = state
        .applicationsForJob(job.id)
        .where((a) => a.status != ApplicationStatus.withdrawn)
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TealHeader(
            padding: const EdgeInsets.fromLTRB(8, 4, 12, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      color: Colors.white,
                    ),
                    const Expanded(
                      child: Text(
                        'Applicants',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_vert_rounded,
                        color: Colors.white,
                      ),
                      position: PopupMenuPosition.under,
                      onSelected: (value) =>
                          _onMenu(context, state, job, value),
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit job'),
                        ),
                        PopupMenuItem(
                          value: 'toggle',
                          child: Text(
                            job.status == JobStatus.open
                                ? 'Close applications'
                                : 'Reopen job',
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete job'),
                        ),
                      ],
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Pill(
                            label: job.status.label,
                            color: Colors.white,
                            background: Colors.white.withValues(alpha: 0.2),
                            dense: true,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${job.payLabel} · ${job.location}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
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
          Expanded(
            child: applications.isEmpty
                ? const EmptyState(
                    icon: Icons.people_outline_rounded,
                    title: 'No applicants yet',
                    message:
                        'Maids matching this job will see it in their feed. '
                        'You can also invite someone from the Maids tab.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 16, bottom: 32),
                    itemCount: applications.length,
                    itemBuilder: (context, i) {
                      final application = applications[i];
                      final maid = state.userById(application.maidId);
                      if (maid == null) return const SizedBox.shrink();

                      return MaidCard(
                        maid: maid,
                        subtitle:
                            '${maid.experienceLabel} · ${application.appliedLabel}',
                        trailing: StatusChip(status: application.status),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MaidProfileView(
                              maidId: maid.id,
                              applicationId: application.id,
                            ),
                          ),
                        ),
                        footer: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                application.message,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                            if (application.proposedRate != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Asking \$${application.proposedRate!.toStringAsFixed(0)} ${job.payType.label}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            _ApplicantActions(
                              application: application,
                              job: job,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _onMenu(
    BuildContext context,
    AppState state,
    Job job,
    String value,
  ) async {
    switch (value) {
      case 'edit':
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => PostJobScreen(job: job)));
      case 'toggle':
        state.setJobStatus(
          job,
          job.status == JobStatus.open ? JobStatus.closed : JobStatus.open,
        );
        if (context.mounted) {
          showAppSnack(
            context,
            job.status == JobStatus.open
                ? 'Job reopened — maids can apply again.'
                : 'Applications closed.',
            success: true,
          );
        }
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Delete this job?'),
            content: const Text(
              'The post and its applications will be removed. This cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (confirmed == true && context.mounted) {
          state.deleteJob(job);
          Navigator.of(context).pop();
        }
    }
  }
}

class _ApplicantActions extends StatelessWidget {
  const _ApplicantActions({required this.application, required this.job});

  final JobApplication application;
  final Job job;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final decided =
        application.status == ApplicationStatus.hired ||
        application.status == ApplicationStatus.declined;

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              final conv = state.conversationWith(
                application.maidId,
                jobId: job.id,
              );
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ChatScreen(conversationId: conv.id),
                ),
              );
            },
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
            label: const Text('Chat'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.border),
              minimumSize: const Size.fromHeight(42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        if (!decided) ...[
          const SizedBox(width: 8),
          if (application.status == ApplicationStatus.pending)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  state.setApplicationStatus(
                    application,
                    ApplicationStatus.shortlisted,
                  );
                  showAppSnack(
                    context,
                    'Added to your shortlist.',
                    success: true,
                  );
                },
                icon: const Icon(Icons.star_border_rounded, size: 18),
                label: const Text('Shortlist'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textDark,
                  side: const BorderSide(color: AppColors.border),
                  minimumSize: const Size.fromHeight(42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: ElevatedButton(
              onPressed: () => _confirmHire(context, state, application, job),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Hire'),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Decline',
            onPressed: () {
              state.setApplicationStatus(
                application,
                ApplicationStatus.declined,
              );
              showAppSnack(context, 'Applicant declined.');
            },
            icon: const Icon(Icons.close_rounded),
            color: AppColors.textMuted,
          ),
        ],
      ],
    );
  }

  Future<void> _confirmHire(
    BuildContext context,
    AppState state,
    JobApplication application,
    Job job,
  ) async {
    final maid = state.userById(application.maidId);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hire ${maid?.name ?? 'this maid'}?'),
        content: Text(
          'The job will be marked as filled and the other applicants will be '
          'told the role is taken. You can still chat about "${job.title}".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hire'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    state.setApplicationStatus(application, ApplicationStatus.hired);
    showAppSnack(
      context,
      '${maid?.name ?? 'Applicant'} hired for ${job.title}.',
      success: true,
    );
  }
}
