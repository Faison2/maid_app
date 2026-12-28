import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/job.dart';
import '../../widgets/ui.dart';
import '../welcome/role_select.dart';
import 'post_job.dart';

/// The employer's own account page.
class EmployerProfileScreen extends StatelessWidget {
  const EmployerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final me = state.me;
    final jobs = state.jobsByEmployer(me.id);

    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        TealHeader(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            children: [
              Row(
                children: [
                  AppAvatar(user: me, size: 64, border: true),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                me.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (me.verified) ...[
                              const SizedBox(width: 5),
                              const Icon(
                                Icons.verified_rounded,
                                size: 17,
                                color: Colors.white,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          me.householdType.isEmpty
                              ? me.city
                              : '${me.householdType} · ${me.city}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 6),
                        RatingRow(
                          rating: me.rating,
                          reviewCount: me.reviewCount,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                  HeaderIconButton(
                    icon: Icons.edit_rounded,
                    onPressed: () => _editProfile(context, state),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  _Stat(value: '${jobs.length}', label: 'Jobs posted'),
                  _Stat(
                    value:
                        '${jobs.where((j) => j.status == JobStatus.open).length}',
                    label: 'Open now',
                  ),
                  _Stat(
                    value: '${state.applicationsForEmployer(me.id).length}',
                    label: 'Applicants',
                  ),
                ],
              ),
            ],
          ),
        ),
        if (me.bio.isNotEmpty) ...[
          const SectionHeader(title: 'About the household'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              me.bio,
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.55,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
        if (me.skills.isNotEmpty) ...[
          const SectionHeader(title: 'Help you usually need'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final s in me.skills) Pill(label: s)],
            ),
          ),
        ],
        const SectionHeader(title: 'Account'),
        _Tile(
          icon: Icons.post_add_rounded,
          label: 'Post a new job',
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const PostJobScreen())),
        ),
        _Tile(
          icon: Icons.edit_rounded,
          label: 'Edit profile',
          onTap: () => _editProfile(context, state),
        ),
        _Tile(icon: Icons.phone_rounded, label: me.phone, onTap: () {}),
        _Tile(icon: Icons.mail_rounded, label: me.email, onTap: () {}),
        _Tile(
          icon: Icons.logout_rounded,
          label: 'Log out',
          danger: true,
          onTap: () => _confirmLogout(context, state),
        ),
      ],
    );
  }

  Future<void> _editProfile(BuildContext context, AppState state) async {
    final me = state.me;
    final name = TextEditingController(text: me.name);
    final phone = TextEditingController(text: me.phone);
    final city = TextEditingController(text: me.city);
    final bio = TextEditingController(text: me.bio);
    var household = me.householdType.isEmpty
        ? Options.householdTypes.first
        : me.householdType;
    final needs = me.skills.toSet();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => DisposeWhenGone(
        controllers: [name, phone, city, bio],
        child: StatefulBuilder(
          builder: (sheetContext, setSheetState) => Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Edit profile',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const FieldLabel('Name'),
                  TextField(controller: name),
                  const SizedBox(height: 14),
                  const FieldLabel('Phone'),
                  TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 14),
                  const FieldLabel('City'),
                  TextField(controller: city),
                  const SizedBox(height: 18),
                  const FieldLabel('Household type'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in Options.householdTypes)
                        SelectChip(
                          label: option,
                          selected: household == option,
                          onTap: () => setSheetState(() => household = option),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const FieldLabel('Help you usually need'),
                  ChipGroup(
                    options: Options.skills,
                    selected: needs,
                    onChanged: () => setSheetState(() {}),
                  ),
                  const SizedBox(height: 18),
                  const FieldLabel('About your home'),
                  TextField(controller: bio, maxLines: 3, maxLength: 240),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {
                      state.updateProfile((user) {
                        user.name = name.text.trim();
                        user.phone = phone.text.trim();
                        user.city = city.text.trim();
                        user.bio = bio.text.trim();
                        user.householdType = household;
                        user.skills = needs.toList();
                      });
                      Navigator.of(sheetContext).pop();
                    },
                    child: const Text('SAVE CHANGES'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, AppState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to continue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    state.logOut();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RoleSelectScreen()),
      (route) => false,
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.error : AppColors.primary;
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 19, color: color),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: danger ? AppColors.error : AppColors.textDark,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textMuted,
      ),
    );
  }
}
