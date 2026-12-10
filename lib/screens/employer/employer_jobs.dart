import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/job.dart';
import '../../widgets/cards.dart';
import '../../widgets/ui.dart';
import 'job_applicants.dart';
import 'post_job.dart';

/// All jobs this employer has posted, with applicant counts.
class EmployerJobsScreen extends StatefulWidget {
  const EmployerJobsScreen({super.key});

  @override
  State<EmployerJobsScreen> createState() => _EmployerJobsScreenState();
}

class _EmployerJobsScreenState extends State<EmployerJobsScreen> {
  JobStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final all = state.jobsByEmployer(state.me.id);
    final shown = _filter == null
        ? all
        : all.where((j) => j.status == _filter).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const PostJobScreen())),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Post a job'),
      ),
      body: Column(
        children: [
          TealHeader(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My job posts',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${all.where((j) => j.status == JobStatus.open).length} open · '
                  '${state.applicationsForEmployer(state.me.id).length} applications',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              children: [
                _Filter(
                  label: 'All',
                  selected: _filter == null,
                  onTap: () => setState(() => _filter = null),
                ),
                for (final status in JobStatus.values) ...[
                  const SizedBox(width: 8),
                  _Filter(
                    label: status.label,
                    selected: _filter == status,
                    onTap: () => setState(
                      () => _filter = _filter == status ? null : status,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? EmptyState(
                    icon: Icons.work_outline_rounded,
                    title: all.isEmpty ? 'No jobs posted yet' : 'Nothing here',
                    message: all.isEmpty
                        ? 'Post a job describing the help you need and maids nearby can apply.'
                        : 'No jobs with that status.',
                    actionLabel: all.isEmpty ? 'Post a job' : null,
                    onAction: all.isEmpty
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const PostJobScreen(),
                            ),
                          )
                        : null,
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 12, bottom: 110),
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      final job = shown[i];
                      final applicants = state.applicationsForJob(job.id);
                      return JobListCard(
                        job: job,
                        employer: null,
                        trailingStatus: JobStatusChip(status: job.status),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => JobApplicantsScreen(jobId: job.id),
                          ),
                        ),
                      ).withApplicantFooter(context, applicants.length, job);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

extension on JobListCard {
  /// Adds the "N applicants" strip under a job card.
  Widget withApplicantFooter(BuildContext context, int count, Job job) {
    return Column(
      children: [
        this,
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 16),
          child: Row(
            children: [
              Icon(
                count == 0
                    ? Icons.hourglass_empty_rounded
                    : Icons.people_alt_rounded,
                size: 15,
                color: count == 0 ? AppColors.textMuted : AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                count == 0
                    ? 'No applicants yet'
                    : '$count applicant${count == 1 ? '' : 's'}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: count == 0 ? AppColors.textMuted : AppColors.primary,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => JobApplicantsScreen(jobId: job.id),
                  ),
                ),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Manage'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Filter extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textDark,
          ),
        ),
      ),
    );
  }
}
