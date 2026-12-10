import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/job.dart';
import '../../widgets/cards.dart';
import '../../widgets/ui.dart';
import 'job_detail.dart';

/// Full job search with text query, category filter and sorting.
class JobSearchScreen extends StatefulWidget {
  const JobSearchScreen({super.key, this.category, this.initialQuery = ''});

  final JobCategory? category;
  final String initialQuery;

  @override
  State<JobSearchScreen> createState() => _JobSearchScreenState();
}

enum _SortBy { newest, payHigh, payLow }

class _JobSearchScreenState extends State<JobSearchScreen> {
  late final TextEditingController _query = TextEditingController(
    text: widget.initialQuery,
  );
  late JobCategory? _category = widget.category;
  _SortBy _sort = _SortBy.newest;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Normalises pay to a rough hourly figure so sorting compares like for like.
  double _comparablePay(Job job) => switch (job.payType) {
    PayType.hourly => job.pay,
    PayType.daily => job.pay / 8,
    PayType.monthly => job.pay / 160,
    PayType.fixed => job.pay / 8,
  };

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    var results = state.searchJobs(query: _query.text, category: _category);
    results = switch (_sort) {
      _SortBy.newest => results,
      _SortBy.payHigh =>
        results..sort((a, b) => _comparablePay(b).compareTo(_comparablePay(a))),
      _SortBy.payLow =>
        results..sort((a, b) => _comparablePay(a).compareTo(_comparablePay(b))),
    };

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TealHeader(
            padding: const EdgeInsets.fromLTRB(12, 4, 20, 20),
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
                        'Find a job',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: AppSearchField(
                    hintText: 'Search jobs, areas, skills…',
                    controller: _query,
                    autofocus:
                        widget.initialQuery.isEmpty && widget.category == null,
                    onChanged: (_) => setState(() {}),
                    trailing: _query.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () => setState(_query.clear),
                          ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 58,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              children: [
                _FilterChip(
                  label: 'All',
                  selected: _category == null,
                  onTap: () => setState(() => _category = null),
                ),
                for (final category in JobCategory.values) ...[
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: category.label,
                    icon: category.icon,
                    selected: _category == category,
                    onTap: () => setState(
                      () => _category = _category == category ? null : category,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${results.length} ${results.length == 1 ? 'job' : 'jobs'} found',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                PopupMenuButton<_SortBy>(
                  initialValue: _sort,
                  onSelected: (v) => setState(() => _sort = v),
                  position: PopupMenuPosition.under,
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: _SortBy.newest,
                      child: Text('Newest first'),
                    ),
                    PopupMenuItem(
                      value: _SortBy.payHigh,
                      child: Text('Highest pay'),
                    ),
                    PopupMenuItem(
                      value: _SortBy.payLow,
                      child: Text('Lowest pay'),
                    ),
                  ],
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.swap_vert_rounded,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        switch (_sort) {
                          _SortBy.newest => 'Newest',
                          _SortBy.payHigh => 'Highest pay',
                          _SortBy.payLow => 'Lowest pay',
                        },
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No jobs match that',
                    message:
                        'Try a different word, or clear the filters to see every open job.',
                    actionLabel: 'Clear filters',
                    onAction: () => setState(() {
                      _query.clear();
                      _category = null;
                    }),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 4, bottom: 24),
                    itemCount: results.length,
                    itemBuilder: (context, i) {
                      final job = results[i];
                      return JobListCard(
                        job: job,
                        employer: state.userById(job.employerId),
                        saved: state.isSaved(job.id),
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: selected ? Colors.white : AppColors.textMuted,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
