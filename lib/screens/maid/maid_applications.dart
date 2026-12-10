import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/application.dart';
import '../../widgets/cards.dart';
import '../../widgets/ui.dart';
import '../chat/chat_screen.dart';
import 'job_detail.dart';

/// Everything the maid has applied to, filterable by status.
class MaidApplicationsScreen extends StatefulWidget {
  const MaidApplicationsScreen({super.key});

  @override
  State<MaidApplicationsScreen> createState() => _MaidApplicationsScreenState();
}

class _MaidApplicationsScreenState extends State<MaidApplicationsScreen> {
  ApplicationStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final all = state.applicationsForMaid(state.me.id);
    final shown = _filter == null
        ? all
        : all.where((a) => a.status == _filter).toList();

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
                  'My applications',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${all.length} total · '
                  '${all.where((a) => a.status == ApplicationStatus.hired).length} hired',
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
                _StatusFilter(
                  label: 'All',
                  selected: _filter == null,
                  onTap: () => setState(() => _filter = null),
                ),
                for (final status in ApplicationStatus.values) ...[
                  const SizedBox(width: 8),
                  _StatusFilter(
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
                    icon: Icons.assignment_outlined,
                    title: all.isEmpty
                        ? 'No applications yet'
                        : 'Nothing in this list',
                    message: all.isEmpty
                        ? 'Browse open jobs and send your first application — it takes a minute.'
                        : 'Try another filter to see your other applications.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 12, bottom: 100),
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      final application = shown[i];
                      final job = state.jobById(application.jobId);
                      if (job == null) return const SizedBox.shrink();
                      final employer = state.userById(job.employerId);

                      return AppCard(
                        margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => JobDetailScreen(jobId: job.id),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: CategoryArt(
                                    category: job.category,
                                    radius: 12,
                                    iconSize: 38,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        job.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${employer?.name ?? 'Employer'} · ${job.location}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusChip(status: application.status),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: application.status.color.withValues(
                                  alpha: 0.08,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    application.status.icon,
                                    size: 16,
                                    color: application.status.color,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      application.status.maidMessage,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: application.status.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Text(
                                  application.appliedLabel,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const Spacer(),
                                TextButton.icon(
                                  onPressed: () {
                                    final conv = state.conversationWith(
                                      job.employerId,
                                      jobId: job.id,
                                    );
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            ChatScreen(conversationId: conv.id),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('Message'),
                                ),
                              ],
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
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({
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
        padding: const EdgeInsets.symmetric(horizontal: 14),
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
