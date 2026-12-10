import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/user.dart';
import '../../widgets/ui.dart';
import '../home_gate.dart';

/// Registration for both roles. Maids get a second step that builds the
/// profile employers will see; employers get a short household step.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _accountKey = GlobalKey<FormState>();
  final _detailsKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _bio = TextEditingController();
  final _rate = TextEditingController();
  final _experience = TextEditingController();

  final _selectedSkills = <String>{};
  final _selectedLanguages = <String>{};
  final _selectedDays = <String>{};
  String _householdType = 'Family';

  int _step = 0;
  bool _obscure = true;
  bool _loading = false;
  bool _acceptedTerms = false;

  bool get _isMaid => widget.role == UserRole.maid;

  @override
  void dispose() {
    for (final c in [
      _name,
      _email,
      _phone,
      _city,
      _password,
      _confirm,
      _bio,
      _rate,
      _experience,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _next() {
    FocusScope.of(context).unfocus();
    if (!_accountKey.currentState!.validate()) return;
    HapticFeedback.selectionClick();
    setState(() => _step = 1);
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
    } else {
      FocusScope.of(context).unfocus();
      setState(() => _step = 0);
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_detailsKey.currentState!.validate()) return;
    if (_isMaid && _selectedSkills.isEmpty) {
      showAppSnack(
        context,
        'Pick at least one skill so employers can find you.',
      );
      return;
    }
    if (!_acceptedTerms) {
      showAppSnack(context, 'Please accept the terms to create your account.');
      return;
    }

    setState(() => _loading = true);
    final state = AppScope.read(context);
    try {
      await state.signUp(
        AppUser(
          id: 'draft',
          role: widget.role,
          name: _name.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          city: _city.text.trim(),
          password: _password.text,
          bio: _bio.text.trim(),
          skills: _selectedSkills.toList(),
          languages: _selectedLanguages.toList(),
          experienceYears: int.tryParse(_experience.text.trim()) ?? 0,
          hourlyRate: double.tryParse(_rate.text.trim()) ?? 0,
          availability: _selectedDays.toList(),
          householdType: _isMaid ? '' : _householdType,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeGate()),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAppSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          TealHeader(
            padding: const EdgeInsets.fromLTRB(12, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: _back,
                      icon: const Icon(Icons.arrow_back_rounded),
                      color: Colors.white,
                    ),
                    Expanded(
                      child: Text(
                        _isMaid
                            ? 'Create maid account'
                            : 'Create employer account',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      _StepDot(index: 1, label: 'Account', active: true),
                      Expanded(
                        child: Container(
                          height: 2,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          color: Colors.white.withValues(
                            alpha: _step == 1 ? 0.9 : 0.3,
                          ),
                        ),
                      ),
                      _StepDot(
                        index: 2,
                        label: _isMaid ? 'Your profile' : 'Household',
                        active: _step == 1,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _step == 0
                  ? _buildAccountStep()
                  : (_isMaid ? _buildMaidStep() : _buildEmployerStep()),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------- step 1

  Widget _buildAccountStep() {
    return SingleChildScrollView(
      key: const ValueKey('account'),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: Form(
        key: _accountKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FieldLabel('Full name'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'e.g. Sara Mensah',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'Enter your full name'
                  : null,
            ),
            const SizedBox(height: 16),
            const FieldLabel('Email'),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'you@example.com',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: (v) {
                final value = v?.trim() ?? '';
                if (value.isEmpty) return 'Enter your email';
                if (!value.contains('@') || !value.contains('.')) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            const FieldLabel('Phone number'),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                hintText: '+1 713 555 0100',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) => (v == null || v.trim().length < 7)
                  ? 'Enter your phone number'
                  : null,
            ),
            const SizedBox(height: 16),
            const FieldLabel('City'),
            TextFormField(
              controller: _city,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'City where you work',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter your city' : null,
            ),
            const SizedBox(height: 16),
            const FieldLabel('Password'),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              decoration: InputDecoration(
                hintText: 'At least 6 characters',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (v) => (v == null || v.length < 6)
                  ? 'Use at least 6 characters'
                  : null,
            ),
            const SizedBox(height: 16),
            const FieldLabel('Confirm password'),
            TextFormField(
              controller: _confirm,
              obscureText: _obscure,
              decoration: const InputDecoration(
                hintText: 'Repeat your password',
                prefixIcon: Icon(Icons.lock_reset_rounded),
              ),
              validator: (v) =>
                  v != _password.text ? 'Passwords do not match' : null,
            ),
            const SizedBox(height: 28),
            ElevatedButton(onPressed: _next, child: const Text('CONTINUE')),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('I already have an account'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------- step 2

  Widget _buildMaidStep() {
    return SingleChildScrollView(
      key: const ValueKey('maid'),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: Form(
        key: _detailsKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This is what employers see when you apply.',
              style: TextStyle(fontSize: 14, color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FieldLabel('Years of experience'),
                      TextFormField(
                        controller: _experience,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: 'e.g. 4'),
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          if (n == null || n < 0 || n > 60) {
                            return 'Enter 0 – 60';
                          }
                          return null;
                        },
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
                        decoration: const InputDecoration(
                          hintText: '22',
                          prefixText: '\$ ',
                        ),
                        validator: (v) {
                          final n = double.tryParse(v?.trim() ?? '');
                          if (n == null || n <= 0) return 'Enter your rate';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const FieldLabel('What can you do?'),
            ChipGroup(
              options: Options.skills,
              selected: _selectedSkills,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 20),
            const FieldLabel('Languages you speak'),
            ChipGroup(
              options: Options.languages,
              selected: _selectedLanguages,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 20),
            const FieldLabel('Days you are available'),
            ChipGroup(
              options: Options.days,
              selected: _selectedDays,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 20),
            const FieldLabel('Short introduction'),
            TextFormField(
              controller: _bio,
              maxLines: 4,
              maxLength: 240,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText:
                    'Tell employers about your experience and what you enjoy doing.',
              ),
              validator: (v) => (v == null || v.trim().length < 20)
                  ? 'Write at least a sentence or two'
                  : null,
            ),
            _terms(),
            const SizedBox(height: 20),
            _submitButton('CREATE MY MAID ACCOUNT'),
          ],
        ),
      ),
    );
  }

  Widget _buildEmployerStep() {
    return SingleChildScrollView(
      key: const ValueKey('employer'),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: Form(
        key: _detailsKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A few details help maids understand the household they would join.',
              style: TextStyle(fontSize: 14, color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            const FieldLabel('Household type'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in Options.householdTypes)
                  SelectChip(
                    label: option,
                    selected: _householdType == option,
                    onTap: () => setState(() => _householdType = option),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const FieldLabel('What help do you usually need?'),
            ChipGroup(
              options: Options.skills,
              selected: _selectedSkills,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 20),
            const FieldLabel('About your home (optional)'),
            TextFormField(
              controller: _bio,
              maxLines: 4,
              maxLength: 240,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText:
                    'e.g. 3-bedroom house in Montrose, two kids and a friendly dog.',
              ),
            ),
            _terms(),
            const SizedBox(height: 20),
            _submitButton('CREATE MY EMPLOYER ACCOUNT'),
          ],
        ),
      ),
    );
  }

  Widget _terms() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: _acceptedTerms,
          activeColor: AppColors.primary,
          onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
        ),
        const Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'I agree to the Terms of Service and Privacy Policy.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
        ),
      ],
    );
  }

  Widget _submitButton(String label) {
    return ElevatedButton(
      onPressed: _loading ? null : _submit,
      child: _loading
          ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Colors.white,
              ),
            )
          : Text(label),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.index,
    required this.label,
    required this.active,
  });

  final int index;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? Colors.white : Colors.white.withValues(alpha: 0.25),
          ),
          alignment: Alignment.center,
          child: Text(
            '$index',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: active ? AppColors.primary : Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: active ? 1 : 0.7),
          ),
        ),
      ],
    );
  }
}
