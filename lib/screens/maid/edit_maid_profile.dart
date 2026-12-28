import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../widgets/profile_photo.dart';
import '../../widgets/ui.dart';

/// Lets a maid keep the profile employers see up to date.
class EditMaidProfileScreen extends StatefulWidget {
  const EditMaidProfileScreen({super.key});

  @override
  State<EditMaidProfileScreen> createState() => _EditMaidProfileScreenState();
}

class _EditMaidProfileScreenState extends State<EditMaidProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final AppState _state = AppScope.read(context);
  late final _name = TextEditingController(text: _state.me.name);
  late final _phone = TextEditingController(text: _state.me.phone);
  late final _city = TextEditingController(text: _state.me.city);
  late final _bio = TextEditingController(text: _state.me.bio);
  late final _rate = TextEditingController(
    text: _state.me.hourlyRate > 0
        ? _state.me.hourlyRate.toStringAsFixed(0)
        : '',
  );
  late final _experience = TextEditingController(
    text: '${_state.me.experienceYears}',
  );

  late final Set<String> _skills = _state.me.skills.toSet();
  late final Set<String> _languages = _state.me.languages.toSet();
  late final Set<String> _days = _state.me.availability.toSet();

  @override
  void dispose() {
    for (final c in [_name, _phone, _city, _bio, _rate, _experience]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_skills.isEmpty) {
      showAppSnack(context, 'Keep at least one skill on your profile.');
      return;
    }
    _state.updateProfile((user) {
      user.name = _name.text.trim();
      user.phone = _phone.text.trim();
      user.city = _city.text.trim();
      user.bio = _bio.text.trim();
      user.hourlyRate = double.tryParse(_rate.text.trim()) ?? user.hourlyRate;
      user.experienceYears =
          int.tryParse(_experience.text.trim()) ?? user.experienceYears;
      user.skills = _skills.toList();
      user.languages = _languages.toList();
      user.availability = _days.toList();
    });
    Navigator.of(context).pop();
    showAppSnack(context, 'Profile updated.', success: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Edit profile'),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('SAVE', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: EditableProfilePhoto(
                  size: 96,
                  border: false,
                  showHint: true,
                ),
              ),
              const SizedBox(height: 12),
              const FieldLabel('Full name'),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                validator: (v) => (v == null || v.trim().length < 2)
                    ? 'Enter your name'
                    : null,
              ),
              const SizedBox(height: 16),
              const FieldLabel('Phone'),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              const FieldLabel('City'),
              TextFormField(
                controller: _city,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Experience (years)'),
                        TextFormField(
                          controller: _experience,
                          keyboardType: TextInputType.number,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Rate per hour'),
                        TextFormField(
                          controller: _rate,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(prefixText: '\$ '),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const FieldLabel('Skills'),
              ChipGroup(
                options: Options.skills,
                selected: _skills,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 20),
              const FieldLabel('Languages'),
              ChipGroup(
                options: Options.languages,
                selected: _languages,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 20),
              const FieldLabel('Available days'),
              ChipGroup(
                options: Options.days,
                selected: _days,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 20),
              const FieldLabel('About me'),
              TextFormField(
                controller: _bio,
                maxLines: 4,
                maxLength: 240,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _save,
                child: const Text('SAVE CHANGES'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
