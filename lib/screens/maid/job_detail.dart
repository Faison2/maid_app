import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/application.dart';
import '../../models/job.dart';
import '../../models/user.dart';
import '../../widgets/cards.dart';
import '../../widgets/ui.dart';
import '../chat/chat_screen.dart';
import '../employer/employer_profile_view.dart';

/// Full job post, with the apply flow for maids.
class JobDetailScreen extends StatelessWidget {
  const JobDetailScreen({super.key, required this.jobId});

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
          message: 'This post is no longer available.',
        ),
      );
    }

    final employer = state.userById(job.employerId);
    final me = state.currentUser;
    final application = me == null ? null : state.applicationFor(job.id, me.id);
    final canApply = me != null && me.isMaid;

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 210,
            backgroundColor: AppColors.primary,
            leading: _RoundIcon(
              icon: Icons.arrow_back_rounded,
              onTap: () => Navigator.of(context).pop(),
            ),
            actions: [
              if (canApply)
                _RoundIcon(
                  icon: state.isSaved(job.id)
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  onTap: () => state.toggleSaved(job.id),
                ),
              const SizedBox(width: 10),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: CategoryArt(
                category: job.category,
                radius: 0,
                iconSize: 150,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Pill(label: job.category.label, dense: true),
                      const SizedBox(width: 6),
                      JobStatusChip(status: job.status),
                      const Spacer(),
                      Text(
                        job.postedLabel,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    job.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        job.payLabel,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        job.payType.label,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Location',
                    value: job.location,
                  ),
                  _InfoRow(
                    icon: Icons.schedule_rounded,
                    label: 'Schedule',
                    value: job.schedule,
                  ),
                  if (job.startDate != null)
                    _InfoRow(
                      icon: Icons.event_rounded,
                      label: 'Starts',
                      value: _formatDate(job.startDate!),
                    ),
                  _InfoRow(
                    icon: Icons.home_work_outlined,
                    label: 'Arrangement',
                    value: job.liveIn ? 'Live-in' : 'Live-out',
                  ),
                  const SizedBox(height: 22),
                  const _SectionTitle('Job description'),
                  Text(
                    job.description,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.55,
                      color: AppColors.textDark,
                    ),
                  ),
                  if (job.requiredSkills.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    const _SectionTitle('Skills needed'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final skill in job.requiredSkills)
                          Pill(label: skill),
                      ],
                    ),
                  ],
                  if (employer != null) ...[
                    const SizedBox(height: 22),
                    const _SectionTitle('Posted by'),
                    _EmployerTile(employer: employer, job: job),
                  ],
                  if (application != null) ...[
                    const SizedBox(height: 22),
                    _ApplicationStatusCard(application: application),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: canApply
          ? _ApplyBar(job: job, application: application)
          : null,
    );
  }

  static String _formatDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}

class _ApplyBar extends StatelessWidget {
  const _ApplyBar({required this.job, required this.application});

  final Job job;
  final JobApplication? application;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final closed = job.status != JobStatus.open;
    final applied = application != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: IconButton(
                tooltip: 'Message employer',
                onPressed: () {
                  final conv = state.conversationWith(
                    job.employerId,
                    jobId: job.id,
                  );
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(conversationId: conv.id),
                    ),
                  );
                },
                icon: const Icon(Icons.chat_bubble_outline_rounded),
                color: AppColors.primary,
                iconSize: 22,
                padding: const EdgeInsets.all(14),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: closed || applied
                    ? null
                    : () => _openApplySheet(context, job),
                style: ElevatedButton.styleFrom(
                  backgroundColor: closed || applied
                      ? AppColors.surface
                      : AppColors.primary,
                  foregroundColor: closed || applied
                      ? AppColors.textMuted
                      : Colors.white,
                  disabledBackgroundColor: AppColors.surface,
                  disabledForegroundColor: AppColors.textMuted,
                ),
                child: Text(
                  closed
                      ? 'THIS JOB IS ${job.status.label.toUpperCase()}'
                      : applied
                      ? 'ALREADY APPLIED'
                      : 'APPLY FOR THIS JOB',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet where the maid writes her pitch and optional rate.
Future<void> _openApplySheet(BuildContext context, Job job) async {
  final state = AppScope.read(context);
  final messageCtrl = TextEditingController(
    text:
        'Hello, I am interested in "${job.title}". I am available for the schedule '
        'you listed and can start right away.',
  );
  final rateCtrl = TextEditingController(
    text: state.me.hourlyRate > 0 ? state.me.hourlyRate.toStringAsFixed(0) : '',
  );
  var sending = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 18,
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Apply to ${job.title}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Introduce yourself — employers read this first.',
                  style: TextStyle(fontSize: 13.5, color: AppColors.textMuted),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: messageCtrl,
                  maxLines: 5,
                  maxLength: 400,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Why are you a good fit for this job?',
                  ),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: rateCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Your rate (optional)',
                    prefixText: '\$ ',
                    suffixText: job.payType.label,
                    prefixIcon: const Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: sending
                      ? null
                      : () async {
                          if (messageCtrl.text.trim().length < 10) {
                            showAppSnack(
                              sheetContext,
                              'Write a short message so the employer knows you.',
                            );
                            return;
                          }
                          setSheetState(() => sending = true);
                          await state.applyToJob(
                            job: job,
                            message: messageCtrl.text.trim(),
                            proposedRate: double.tryParse(rateCtrl.text.trim()),
                          );
                          if (!sheetContext.mounted) return;
                          Navigator.of(sheetContext).pop();
                          showAppSnack(
                            context,
                            'Application sent to the employer.',
                            success: true,
                          );
                        },
                  child: sending
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : const Text('SEND APPLICATION'),
                ),
              ],
            ),
          );
        },
      );
    },
  );

  messageCtrl.dispose();
  rateCtrl.dispose();
}

class _ApplicationStatusCard extends StatelessWidget {
  const _ApplicationStatusCard({required this.application});

  final JobApplication application;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusChip(status: application.status),
              const Spacer(),
              Text(
                application.appliedLabel,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            application.status.maidMessage,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            application.message,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AppColors.textMuted,
            ),
          ),
          if (application.status == ApplicationStatus.pending ||
              application.status == ApplicationStatus.shortlisted) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  state.withdrawApplication(application);
                  showAppSnack(context, 'Application withdrawn.');
                },
                icon: const Icon(Icons.undo_rounded, size: 18),
                label: const Text('Withdraw application'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmployerTile extends StatelessWidget {
  const _EmployerTile({required this.employer, required this.job});

  final AppUser employer;
  final Job job;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EmployerProfileView(employerId: employer.id),
        ),
      ),
      child: Row(
        children: [
          AppAvatar(user: employer, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        employer.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    if (employer.verified) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.verified_rounded,
                        size: 15,
                        color: AppColors.primary,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  employer.householdType.isEmpty
                      ? employer.city
                      : '${employer.householdType} · ${employer.city}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                RatingRow(
                  rating: employer.rating,
                  reviewCount: employer.reviewCount,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15.5,
          fontWeight: FontWeight.w800,
          color: AppColors.textDark,
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.white.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 19, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}
