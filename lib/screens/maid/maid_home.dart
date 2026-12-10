import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/application.dart';
import '../../models/job.dart';
import '../../widgets/cards.dart';
import '../../widgets/ui.dart';
import 'job_detail.dart';
import 'job_search.dart';

/// Maid landing page: search, categories, matched jobs, latest postings.
class MaidHomeScreen extends StatelessWidget {
  const MaidHomeScreen({super.key, this.onSeeApplications, this.onOpenProfile});

  final VoidCallback? onSeeApplications;
  final VoidCallback? onOpenProfile;

  void _openSearch(BuildContext context, {JobCategory? category}) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => JobSearchScreen(category: category)),
    );
  }

  void _openJob(BuildContext context, Job job) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => JobDetailScreen(jobId: job.id)));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final me = state.me;
    final jobs = state.openJobs;

    // Jobs whose required skills overlap what she listed on her profile.
    final matched = jobs
        .where(
          (j) => j.requiredSkills.any(
            (s) => me.skills.any(
              (own) =>
                  own.toLowerCase().contains(s.toLowerCase()) ||
                  s.toLowerCase().contains(own.toLowerCase()),
            ),
          ),
        )
        .toList();
    final recommended = matched.isEmpty
        ? jobs.take(5).toList()
        : matched.take(5).toList();
    final pendingCount = state
        .applicationsForMaid(me.id)
        .where(
          (a) =>
              a.status == ApplicationStatus.pending ||
              a.status == ApplicationStatus.shortlisted,
        )
        .length;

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
                        const Text(
                          'Your location',
                          style: TextStyle(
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
                    badgeCount: pendingCount,
                    onPressed: () => onSeeApplications?.call(),
                  ),
                  const SizedBox(width: 10),
                  AppAvatar(user: me, border: true, onTap: onOpenProfile),
                ],
              ),
              const SizedBox(height: 18),
              AppSearchField(
                hintText: 'Try cleaning, cooking, childcare…',
                readOnly: true,
                onTap: () => _openSearch(context),
              ),
              const SizedBox(height: 16),
              _MatchBanner(
                matchCount: matched.length,
                onTap: () => _openSearch(context),
              ),
            ],
          ),
        ),
        SectionHeader(
          title: 'Browse by category',
          onAction: () => _openSearch(context),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.45,
            children: [
              for (final category in JobCategory.values)
                CategoryTile(
                  category: category,
                  onTap: () => _openSearch(context, category: category),
                ),
            ],
          ),
        ),
        SectionHeader(
          title: matched.isEmpty ? 'Jobs near you' : 'Matched to your skills',
          onAction: () => _openSearch(context),
        ),
        SizedBox(
          height: 170,
          child: recommended.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'No open jobs right now — check back soon.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: recommended.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) => JobFeatureCard(
                    job: recommended[i],
                    onTap: () => _openJob(context, recommended[i]),
                  ),
                ),
        ),
        SectionHeader(
          title: 'Latest job posts',
          onAction: () => _openSearch(context),
        ),
        if (jobs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Text(
              'Nothing posted yet. New jobs will appear here.',
              style: TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          for (final job in jobs.take(6))
            JobListCard(
              job: job,
              employer: state.userById(job.employerId),
              saved: state.isSaved(job.id),
              onToggleSave: () => state.toggleSaved(job.id),
              onTap: () => _openJob(context, job),
            ),
        const SizedBox(height: 90),
      ],
    );
  }
}

/// The "YOUR HOME, MANAGED BY AI" slot from the reference, repurposed as a
/// match summary for the maid.
class _MatchBanner extends StatelessWidget {
  const _MatchBanner({required this.matchCount, required this.onTap});

  final int matchCount;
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
                  Icons.auto_awesome_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      matchCount > 0
                          ? '$matchCount JOBS MATCH YOUR SKILLS'
                          : 'FIND YOUR NEXT JOB',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Apply in a tap, chat with the employer',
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
