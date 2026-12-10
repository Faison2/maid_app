import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../widgets/cards.dart';
import '../../widgets/ui.dart';
import 'maid_profile_view.dart';

/// Directory of registered maids an employer can search and invite.
class BrowseMaidsScreen extends StatefulWidget {
  const BrowseMaidsScreen({super.key});

  @override
  State<BrowseMaidsScreen> createState() => _BrowseMaidsScreenState();
}

class _BrowseMaidsScreenState extends State<BrowseMaidsScreen> {
  final _query = TextEditingController();
  final _skills = <String>{};

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final noneRegistered = state.maids.isEmpty;
    var results = state.searchMaids(query: _query.text);
    if (_skills.isNotEmpty) {
      results = results
          .where((m) => m.skills.any((s) => _skills.contains(s)))
          .toList();
    }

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
                  'Find a maid',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                AppSearchField(
                  hintText: 'Search by name, skill or area…',
                  controller: _query,
                  onChanged: (_) => setState(() {}),
                  trailing: _query.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => setState(_query.clear),
                        ),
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
                for (final skill in Options.skills) ...[
                  SelectChip(
                    label: skill,
                    selected: _skills.contains(skill),
                    onTap: () => setState(() {
                      if (!_skills.remove(skill)) _skills.add(skill);
                    }),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
            child: Row(
              children: [
                Text(
                  '${results.length} maid${results.length == 1 ? '' : 's'} available',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const Spacer(),
                if (_skills.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(_skills.clear),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Clear filters'),
                  ),
              ],
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? (noneRegistered
                      ? const EmptyState(
                          icon: Icons.person_search_rounded,
                          title: 'No maids registered yet',
                          message:
                              'Once maids sign up they appear here, and they can '
                              'apply to the jobs you post.',
                        )
                      : EmptyState(
                          icon: Icons.person_search_rounded,
                          title: 'No maids match that',
                          message:
                              'Try a different skill, or clear the filters to see '
                              'everyone registered.',
                          actionLabel: 'Clear filters',
                          onAction: () => setState(() {
                            _skills.clear();
                            _query.clear();
                          }),
                        ))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 100),
                    itemCount: results.length,
                    itemBuilder: (context, i) {
                      final maid = results[i];
                      return MaidCard(
                        maid: maid,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MaidProfileView(maidId: maid.id),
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
