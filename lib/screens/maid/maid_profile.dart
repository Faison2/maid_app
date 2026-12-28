import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/application.dart';
import '../../widgets/profile_photo.dart';
import '../../widgets/ui.dart';
import '../welcome/role_select.dart';
import 'edit_maid_profile.dart';

/// The maid's own profile: the card employers see, plus account actions.
class MaidProfileScreen extends StatelessWidget {
  const MaidProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final me = state.me;
    final applications = state.applicationsForMaid(me.id);
    final hired = applications
        .where((a) => a.status == ApplicationStatus.hired)
        .length;

    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        TealHeader(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Column(
            children: [
              Row(
                children: [
                  const EditableProfilePhoto(size: 64),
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
                          '${me.experienceLabel} · ${me.city}',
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
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const EditMaidProfileScreen(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  _Stat(value: '${applications.length}', label: 'Applications'),
                  _Stat(value: '$hired', label: 'Jobs won'),
                  _Stat(
                    value: me.hourlyRate > 0
                        ? '\$${me.hourlyRate.toStringAsFixed(0)}'
                        : '—',
                    label: 'Per hour',
                  ),
                ],
              ),
            ],
          ),
        ),
        if (me.bio.isNotEmpty) ...[
          const SectionHeader(title: 'About me'),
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
          const SectionHeader(title: 'Skills'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final s in me.skills) Pill(label: s)],
            ),
          ),
        ],
        if (me.availability.isNotEmpty) ...[
          const SectionHeader(title: 'Availability'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in me.availability)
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
        if (me.languages.isNotEmpty) ...[
          const SectionHeader(title: 'Languages'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final l in me.languages) Pill(label: l)],
            ),
          ),
        ],
        const SectionHeader(title: 'Account'),
        _Tile(
          icon: Icons.edit_rounded,
          label: 'Edit profile',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const EditMaidProfileScreen()),
          ),
        ),
        _Tile(icon: Icons.phone_rounded, label: me.phone, onTap: () {}),
        _Tile(icon: Icons.mail_rounded, label: me.email, onTap: () {}),
        _Tile(
          icon: Icons.logout_rounded,
          label: 'Log out',
          danger: true,
          onTap: () => _confirmLogout(context),
        ),
      ],
    );
  }
}

Future<void> _confirmLogout(BuildContext context) async {
  final state = AppScope.read(context);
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
