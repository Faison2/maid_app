import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/app_state.dart';
import '../../main.dart';
import '../../models/user.dart';
import '../../widgets/photo_background.dart';
import '../../widgets/ui.dart';
import '../auth/signup.dart';
import '../home_gate.dart';
import '../welcome/role_select.dart';

/// Login for the role picked on [RoleSelectScreen].
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      await AppScope.read(context).logIn(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
        role: widget.role,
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

  Future<void> _forgotPassword() async {
    final email = TextEditingController(text: _emailCtrl.text.trim());
    final address = await showDialog<String>(
      context: context,
      builder: (dialogContext) => DisposeWhenGone(
        controllers: [email],
        child: AlertDialog(
          title: const Text('Reset your password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'We will send a reset link to the email on your account.',
                style: TextStyle(fontSize: 13.5, color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'you@example.com'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(email.text.trim()),
              child: const Text('Send link'),
            ),
          ],
        ),
      ),
    );
    if (address == null || !mounted) return;
    if (!address.contains('@')) {
      showAppSnack(context, 'Enter the email address on your account.');
      return;
    }
    try {
      await AppScope.read(context).sendPasswordReset(address);
      if (!mounted) return;
      showAppSnack(
        context,
        'Reset link sent — check your inbox.',
        success: true,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.message);
    }
  }

  void _goToSignUp() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => SignUpScreen(role: widget.role)));
  }

  /// Back to the maid / employer choice.
  void _changeRole() {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      nav.pushReplacement(
        MaterialPageRoute(builder: (_) => const RoleSelectScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMaid = widget.role == UserRole.maid;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: PhotoBackground(
            tint: PhotoTint.login,
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TopBar(role: widget.role, onChangeRole: _changeRole),
                      const Spacer(),
                      _Reveal(delay: 0.0, child: _Hero(isMaid: isMaid)),
                      const SizedBox(height: 22),
                      _Reveal(
                        delay: 0.15,
                        slide: 0.18,
                        child: _Panel(
                          child: Form(
                            key: _formKey,
                            child: AutofillGroup(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _GlowField(
                                    controller: _emailCtrl,
                                    label: 'Email address',
                                    icon: Icons.alternate_email_rounded,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    validator: (v) {
                                      final t = v?.trim() ?? '';
                                      if (t.isEmpty) {
                                        return 'Enter your email address';
                                      }
                                      if (!t.contains('@')) {
                                        return 'That email does not look right';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  _GlowField(
                                    controller: _passwordCtrl,
                                    label: 'Password',
                                    icon: Icons.lock_rounded,
                                    obscureText: _obscure,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    onSubmitted: (_) => _submit(),
                                    validator: (v) =>
                                        (v == null || v.length < 6)
                                        ? 'Password must be at least 6 characters'
                                        : null,
                                    trailing: IconButton(
                                      tooltip: _obscure
                                          ? 'Show password'
                                          : 'Hide password',
                                      icon: Icon(
                                        _obscure
                                            ? Icons.visibility_off_rounded
                                            : Icons.visibility_rounded,
                                        color: AppColors.textMuted,
                                        size: 21,
                                      ),
                                      onPressed: () =>
                                          setState(() => _obscure = !_obscure),
                                    ),
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: _forgotPassword,
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.primary,
                                        textStyle: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      child: const Text('Forgot password?'),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  _GradientButton(
                                    label: 'Log in as ${widget.role.label}',
                                    loading: _loading,
                                    onPressed: _submit,
                                  ),
                                  const SizedBox(height: 22),
                                  _SignUpCard(
                                    isMaid: isMaid,
                                    onTap: _goToSignUp,
                                  ),
                                  const SizedBox(height: 20),
                                  const _TrustRow(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades and slides its child in shortly after the screen opens.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.child, this.delay = 0, this.slide = 0.08});

  final Widget child;

  /// Start, as a fraction of the 900 ms entrance.
  final double delay;

  /// Start offset, as a fraction of the child's height.
  final double slide;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Interval(delay, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: FractionalTranslation(
          translation: Offset(0, slide * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.role, required this.onChangeRole});

  final UserRole role;
  final VoidCallback onChangeRole;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: Row(
          children: [
            _Glass(
              shape: BoxShape.circle,
              child: IconButton(
                tooltip: 'Back',
                onPressed: onChangeRole,
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Image.asset(
                'assets/images/logo.png',
                width: 36,
                height: 36,
              ),
            ),
            const SizedBox(width: 9),
            const Expanded(
              child: Text(
                kAppName,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            _RoleBadge(role: role, onTap: onChangeRole),
          ],
        ),
      ),
    );
  }
}

/// Frosted, translucent surface for controls that sit on the photo.
class _Glass extends StatelessWidget {
  const _Glass({required this.child, this.shape = BoxShape.rectangle});

  final Widget child;
  final BoxShape shape;

  @override
  Widget build(BuildContext context) {
    final radius = shape == BoxShape.circle ? null : BorderRadius.circular(30);
    final clipper = shape == BoxShape.circle
        ? ClipOval(child: _blur())
        : ClipRRect(borderRadius: radius!, child: _blur());
    return clipper;
  }

  Widget _blur() => BackdropFilter(
    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: shape,
        borderRadius: shape == BoxShape.circle
            ? null
            : BorderRadius.circular(30),
        color: Colors.white.withAlpha(38),
        border: Border.all(color: Colors.white.withAlpha(70)),
      ),
      child: child,
    ),
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.isMaid});

  final bool isMaid;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isMaid ? 'MAID ACCOUNT' : 'EMPLOYER ACCOUNT',
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text.rich(
            TextSpan(
              style: TextStyle(
                color: Colors.white,
                fontSize: 40,
                height: 1.02,
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
              ),
              children: [
                TextSpan(text: 'Welcome\nback'),
                TextSpan(
                  text: '.',
                  style: TextStyle(color: AppColors.accent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            isMaid
                ? 'Log in to find jobs near you and chat with employers.'
                : 'Log in to hire trusted help and manage your jobs.',
            style: TextStyle(
              color: Colors.white.withAlpha(225),
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// White sheet that holds the form, rounded at the top.
class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(22, 14, 22, 20 + bottom),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(60),
            blurRadius: 30,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Text field with a floating label that lifts and glows teal on focus.
class _GlowField extends StatefulWidget {
  const _GlowField({
    required this.controller,
    required this.label,
    required this.icon,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.obscureText = false,
    this.onSubmitted,
    this.trailing,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final ValueChanged<String>? onSubmitted;
  final Widget? trailing;

  @override
  State<_GlowField> createState() => _GlowFieldState();
}

class _GlowFieldState extends State<_GlowField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    OutlineInputBorder border(Color c, [double w = 1.2]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: c, width: w),
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          if (focused)
            BoxShadow(
              color: AppColors.primary.withAlpha(45),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: TextFormField(
        controller: widget.controller,
        focusNode: _focus,
        validator: widget.validator,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        obscureText: widget.obscureText,
        onFieldSubmitted: widget.onSubmitted,
        style: const TextStyle(
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textDark,
        ),
        decoration: InputDecoration(
          labelText: widget.label,
          floatingLabelStyle: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
          filled: true,
          fillColor: focused ? Colors.white : AppColors.surface,
          contentPadding: const EdgeInsets.fromLTRB(4, 18, 12, 18),
          prefixIcon: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: focused
                    ? AppColors.primary
                    : AppColors.primary.withAlpha(22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                widget.icon,
                size: 19,
                color: focused ? Colors.white : AppColors.primary,
              ),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 60),
          suffixIcon: widget.trailing,
          border: border(AppColors.border),
          enabledBorder: border(AppColors.border),
          focusedBorder: border(AppColors.primary, 1.6),
          errorBorder: border(AppColors.error),
          focusedErrorBorder: border(AppColors.error, 1.6),
        ),
      ),
    );
  }
}

/// Teal gradient call to action with a gold arrow; squeezes when pressed.
class _GradientButton extends StatefulWidget {
  const _GradientButton({
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  State<_GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<_GradientButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = !widget.loading;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedScale(
          scale: _down ? 0.97 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            height: 60,
            padding: const EdgeInsets.only(left: 22, right: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryLight, AppColors.primaryDark],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDark.withAlpha(55),
                  blurRadius: 26,
                  spreadRadius: -6,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: widget.loading
                        ? const Align(
                            key: ValueKey('loading'),
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            ),
                          )
                        : Text(
                            widget.label,
                            key: const ValueKey('label'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.primaryDark,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SignUpCard extends StatelessWidget {
  const _SignUpCard({required this.isMaid, required this.onTap});

  final bool isMaid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accent.withAlpha(30),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: AppColors.primary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'New to Maid Match?',
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isMaid
                          ? 'Create a free maid profile'
                          : 'Create a free employer account',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Text(
                'Sign up',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrustRow extends StatelessWidget {
  const _TrustRow();

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String text) => Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(height: 4),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    return Row(
      children: [
        item(Icons.verified_rounded, 'Verified\nprofiles'),
        item(Icons.lock_rounded, 'Private\nchat'),
        item(Icons.volunteer_activism_rounded, 'Free to\njoin'),
      ],
    );
  }
}

/// "Maid · Change" pill on the photo; tapping it goes back to the choice.
class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role, required this.onTap});

  final UserRole role;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Logging in as ${role.label}. Change role',
      excludeSemantics: true,
      child: _Glass(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(11, 8, 13, 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(role.icon, size: 16, color: Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    role.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Change',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
