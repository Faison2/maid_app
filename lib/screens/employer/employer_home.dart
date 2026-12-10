import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/application.dart';
import '../../models/job.dart';
import '../../widgets/cards.dart';
import '../../widgets/ui.dart';
import 'browse_maids.dart';
import 'job_applicants.dart';
import 'maid_profile_view.dart';
import 'post_job.dart';

/// Employer landing page: post a job, see new applicants, manage open posts.
class EmployerHomeScreen extends StatelessWidget {
  const EmployerHomeScreen({super.key, this.onSeeJobs, this.onFindMaids});

  final VoidCallback? onSeeJobs;
  final VoidCallback? onFindMaids;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final me = state.me;
    final myJobs = state.jobsByEmployer(me.id);
    final openJobs = myJobs.where((j) => j.status == JobStatus.open).toList();
    final applications = state.applicationsForEmployer(me.id);
    final newApplications = applications
        .where((a) => a.status == ApplicationStatus.pending)
        .toList();
    final topMaids = state.searchMaids().take(5).toList();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        TealHeader(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    color: Colors.white70,
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, ${me.name.split(' ').first}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                          ),
                        ),
                        Text(
                          me.city,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  HeaderIconButton(
                    icon: Icons.notifications_none_rounded,
                    badgeCount: newApplications.length,
                    onPressed: () => onSeeJobs?.call(),
                  ),
                  const SizedBox(width: 10),
                  AppAvatar(user: me, border: true),
                ],
              ),
              const SizedBox(height: 18),
              AppSearchField(
                hintText: 'Search maids by skill or name…',
                readOnly: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BrowseMaidsScreen()),
                ),
              ),
              const SizedBox(height: 16),
              _PostJobBanner(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PostJobScreen()),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: _StatCard(
                  value: '${openJobs.length}',
                  label: 'Open jobs',
                  icon: Icons.work_outline_rounded,
                  onTap: onSeeJobs,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  value: '${newApplications.length}',
                  label: 'New applicants',
                  icon: Icons.person_add_alt_1_rounded,
                  onTap: onSeeJobs,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  value:
                      '${myJobs.where((j) => j.status == JobStatus.filled).length}',
                  label: 'Filled',
                  icon: Icons.verified_rounded,
                  onTap: onSeeJobs,
                ),
              ),
            ],
          ),
        ),
        SectionHeader(
          title: 'Latest applicants',
          onAction: myJobs.isEmpty ? null : onSeeJobs,
        ),
        if (applications.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: AppCard(
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const PostJobScreen())),
              child: const Row(
                children: [
                  Icon(Icons.inbox_rounded, color: AppColors.textMuted),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No applications yet. Post a job and maids nearby will apply.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          for (final application in applications.take(3))
            Builder(
              builder: (context) {
                final maid = state.userById(application.maidId);
                final job = state.jobById(application.jobId);
                if (maid == null || job == null) return const SizedBox.shrink();
                return MaidCard(
                  maid: maid,
                  subtitle: 'Applied to ${job.title}',
                  trailing: StatusChip(status: application.status),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MaidProfileView(
                        maidId: maid.id,
                        applicationId: application.id,
                      ),
                    ),
                  ),
                  footer: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  JobApplicantsScreen(jobId: job.id),
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.border),
                            minimumSize: const Size.fromHeight(42),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Review applicants'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        SectionHeader(
          title: 'Your job posts',
          onAction: myJobs.isEmpty ? null : onSeeJobs,
        ),
        if (myJobs.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: AppCard(
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const PostJobScreen())),
              child: const Row(
                children: [
                  Icon(
                    Icons.add_circle_outline_rounded,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Post your first job — it takes about a minute.',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          for (final job in myJobs.take(3))
            JobListCard(
              job: job,
              employer: null,
              trailingStatus: JobStatusChip(status: job.status),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => JobApplicantsScreen(jobId: job.id),
                ),
              ),
            ),
        SectionHeader(title: 'Top rated maids', onAction: onFindMaids),
        SizedBox(
          height: 150,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: topMaids.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final maid = topMaids[i];
              return GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MaidProfileView(maidId: maid.id),
                  ),
                ),
                child: Container(
                  width: 140,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppAvatar(user: maid, size: 44),
                      const Spacer(),
                      Text(
                        maid.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        maid.skills.isEmpty ? maid.city : maid.skills.first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      RatingRow(
                        rating: maid.rating,
                        reviewCount: maid.reviewCount,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 90),
      ],
    );
  }
}

class _PostJobBanner extends StatelessWidget {
  const _PostJobBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.post_add_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'POST A JOB',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Describe the help you need, get applicants today',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white70),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    this.onTap,
  });

  final String value;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
