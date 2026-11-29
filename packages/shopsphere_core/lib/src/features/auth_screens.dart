import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/bootstrap.dart';
import '../design/tokens.dart';
import '../design/widgets/common.dart';
import '../design/widgets/dialogs.dart';
import '../design/widgets/location_fields.dart';
import '../utils/pk_locations.dart';
import '../utils/validators.dart';
import 'support_screens.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40, this.showName = true, this.caption});
  final double size;
  final bool showName;
  final String? caption;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        BrandLogo(size: size),
        if (showName) ...[
          SizedBox(width: size * 0.25),
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('ShopSphere', style: Theme.of(context).textTheme.titleLarge!.copyWith(fontSize: size * 0.48, height: 1.1)),
            if (caption != null) Text(caption!, style: Theme.of(context).textTheme.bodySmall!.copyWith(fontWeight: FontWeight.w600, color: AppColors.primary)),
          ]),
        ],
      ]);
}

/// Layout shared by every authentication screen.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.title, this.subtitle, required this.children, this.showBack = true, this.caption});
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool showBack;
  final String? caption;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: showBack ? AppBar() : null,
        body: SafeArea(
          child: ResponsiveCenter(
            maxWidth: 460,
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 12, 24, 32), children: [
              if (!showBack) const SizedBox(height: 24),
              Align(alignment: Alignment.centerLeft, child: BrandMark(size: 38, caption: caption)),
              const SizedBox(height: 28),
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              if (subtitle != null) ...[const SizedBox(height: 6), Text(subtitle!, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.textSecondary))],
              const SizedBox(height: 24),
              ...children,
            ]),
          ),
        ),
      );
}

class PasswordField extends StatefulWidget {
  const PasswordField({super.key, required this.controller, this.label = 'Password', this.validator, this.textInputAction = TextInputAction.done, this.onSubmitted});
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;
  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: _hidden,
        autofillHints: const [AutofillHints.password],
        textInputAction: widget.textInputAction,
        onFieldSubmitted: widget.onSubmitted,
        validator: widget.validator ?? (v) => Validators.required(v, 'Password'),
        decoration: InputDecoration(
          labelText: widget.label,
          prefixIcon: const Icon(Icons.lock_outline_rounded),
          suffixIcon: IconButton(
            tooltip: _hidden ? 'Show password' : 'Hide password',
            icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () => setState(() => _hidden = !_hidden),
          ),
        ),
      );
}

/// Email + password sign in. [onSignedIn] runs after a successful sign-in so the app always leaves this screen.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key, required this.title, required this.subtitle, this.onForgotPassword, required this.onSignedIn, this.onCreateAccount, this.caption, this.staffNotice, this.createAccountLabel = 'Create account', this.notice});
  final String title;
  final String subtitle;
  final VoidCallback? onForgotPassword;

  /// Shown above the form, e.g. after a password reset.
  final String? notice;
  final VoidCallback onSignedIn;
  final VoidCallback? onCreateAccount;
  final String? caption;
  final String? staffNotice;
  final String createAccountLabel;
  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final ok = await runAction(context, () => ref.read(backendProvider).auth.signIn(_email.text, _password.text));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      ref.invalidate(profileProvider);
      widget.onSignedIn();
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = ref.watch(isPreviewProvider);
    return AuthScaffold(
      title: widget.title,
      subtitle: widget.subtitle,
      showBack: Navigator.of(context).canPop(),
      caption: widget.caption,
      children: [
        if (widget.notice != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.success.withValues(alpha: 0.3))),
            child: Row(children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.success),
              const SizedBox(width: 10),
              Expanded(child: Text(widget.notice!, style: Theme.of(context).textTheme.bodyMedium)),
            ]),
          ),
          const SizedBox(height: 20),
        ],
        if (preview) ...[
          AppCard(
            tinted: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Preview mode', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              Text('No Supabase project is connected, so sign-in is turned off. Explore with clearly labelled sample data.', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              AppButton(
                label: 'Explore preview',
                icon: Icons.visibility_outlined,
                expand: true,
                onPressed: () async {
                  await ref.read(backendProvider).auth.enterPreview();
                  widget.onSignedIn();
                },
              ),
            ]),
          ),
          const SizedBox(height: 24),
        ],
        AutofillGroup(
          child: Form(
            key: _form,
            child: Column(children: [
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: Validators.email,
                decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
              ),
              const SizedBox(height: 14),
              PasswordField(controller: _password, onSubmitted: (_) => _submit()),
            ]),
          ),
        ),
        if (widget.onForgotPassword != null)
          Align(alignment: Alignment.centerRight, child: TextButton(onPressed: widget.onForgotPassword, child: const Text('Forgot password?')))
        else
          const SizedBox(height: 20),
        const SizedBox(height: 6),
        AppButton(label: 'Sign in', expand: true, loading: _busy, onPressed: _submit),
        if (widget.staffNotice != null) ...[
          const SizedBox(height: 20),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.admin_panel_settings_outlined, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(child: Text(widget.staffNotice!, style: Theme.of(context).textTheme.bodySmall)),
          ]),
        ],
        if (widget.onCreateAccount != null) ...[
          const SizedBox(height: 20),
          Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text('New to ShopSphere?', style: Theme.of(context).textTheme.bodyMedium),
            TextButton(onPressed: widget.onCreateAccount, child: Text(widget.createAccountLabel)),
          ]),
        ],
      ],
    );
  }
}

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key, required this.onRegistered, required this.onSignIn, this.caption, this.title = 'Create your account', this.subtitle = 'Shop smarter, compare better and buy with confidence.'});
  final void Function(String email) onRegistered;
  final VoidCallback onSignIn;
  final String? caption;
  final String title;
  final String subtitle;
  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _referral = TextEditingController();
  PkCityRef? _city;
  bool _accepted = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password, _confirm, _referral]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (!_accepted) {
      showAppSnack(context, 'Please accept the terms and privacy policy to continue.', error: true);
      return;
    }
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      () => ref.read(backendProvider).auth.signUp(
            fullName: _name.text,
            email: _email.text,
            password: _password.text,
            phone: _phone.text.isEmpty ? null : Validators.normalisePkPhone(_phone.text),
            city: _city?.city,
            district: _city?.district,
            province: _city?.province,
            referralCode: _referral.text,
          ),
    );
    if (mounted) setState(() => _busy = false);
    if (ok && mounted) widget.onRegistered(_email.text.trim());
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
        title: widget.title,
        subtitle: widget.subtitle,
        caption: widget.caption,
        children: [
          Form(
            key: _form,
            child: Column(children: [
              TextFormField(controller: _name, textCapitalization: TextCapitalization.words, textInputAction: TextInputAction.next, validator: (v) => Validators.required(v, 'Full name'), decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline_rounded))),
              const SizedBox(height: 14),
              TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next, validator: Validators.email, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded))),
              const SizedBox(height: 14),
              TextFormField(controller: _phone, keyboardType: TextInputType.phone, textInputAction: TextInputAction.next, validator: (v) => Validators.pkPhone(v, optional: true), decoration: const InputDecoration(labelText: 'Mobile number (optional)', hintText: '0300 1234567', prefixIcon: Icon(Icons.phone_iphone_rounded))),
              const SizedBox(height: 14),
              CityPickerField(value: _city, onChanged: (c) => setState(() => _city = c)),
              const SizedBox(height: 14),
              PasswordField(controller: _password, validator: Validators.password, textInputAction: TextInputAction.next),
              const SizedBox(height: 14),
              PasswordField(controller: _confirm, label: 'Confirm password', validator: (v) => v != _password.text ? 'Passwords do not match' : null),
              const SizedBox(height: 14),
              TextFormField(controller: _referral, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Referral code (optional)', prefixIcon: Icon(Icons.card_giftcard_rounded))),
            ]),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _accepted,
            onChanged: (v) => setState(() => _accepted = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text('I agree to the ShopSphere terms of use and privacy policy', style: Theme.of(context).textTheme.bodySmall!.copyWith(color: AppColors.text)),
          ),
          const SizedBox(height: 8),
          AppButton(label: 'Create account', expand: true, loading: _busy, onPressed: _submit),
          const SizedBox(height: 12),
          Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text('Already have an account?', style: Theme.of(context).textTheme.bodyMedium),
            TextButton(onPressed: widget.onSignIn, child: const Text('Sign in')),
          ]),
        ],
      );
}

/// Resend button with a 60-second cooldown.
class ResendButton extends StatefulWidget {
  const ResendButton({super.key, required this.onResend, this.label = 'Resend link'});
  final Future<void> Function() onResend;
  final String label;
  @override
  State<ResendButton> createState() => _ResendButtonState();
}

class _ResendButtonState extends State<ResendButton> {
  int _seconds = 60;
  Timer? _timer;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    setState(() => _seconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _seconds--);
      if (_seconds <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppButton(
        label: _seconds > 0 ? '${widget.label} in ${_seconds}s' : widget.label,
        variant: AppButtonVariant.secondary,
        expand: true,
        loading: _busy,
        onPressed: _seconds > 0
            ? null
            : () async {
                setState(() => _busy = true);
                final ok = await runAction(context, widget.onResend, success: 'A new link is on its way');
                if (mounted) setState(() => _busy = false);
                if (ok) _start();
              },
      );
}

/// After sign-up: tell the user to open the verification link in their email. Opening it on this phone
/// launches the app (deep link) and signs them in automatically.
/// Shared messenger so auth-link feedback can be shown from above the router. Pass it to `MaterialApp.scaffoldMessengerKey`.
final shopSphereMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Shows a message when an email verification or password-reset link could not sign the user in.
/// Wrap the app with it in `MaterialApp.builder`.
class AuthLinkListener extends ConsumerStatefulWidget {
  const AuthLinkListener({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<AuthLinkListener> createState() => _AuthLinkListenerState();
}

class _AuthLinkListenerState extends ConsumerState<AuthLinkListener> {
  StreamSubscription<String>? _sub;
  @override
  void initState() {
    super.initState();
    _sub = ref.read(backendProvider).auth.authLinkErrors().listen((message) {
      shopSphereMessengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 6)));
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class CheckEmailScreen extends ConsumerWidget {
  const CheckEmailScreen({super.key, required this.email, required this.onContinue, this.title = 'Verify your email', this.purpose = 'activate your account'});
  final String email;
  final VoidCallback onContinue;
  final String title;
  final String purpose;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return AuthScaffold(
      title: title,
      subtitle: 'We sent a link to $email. Open it to $purpose.',
      children: [
        AppCard(
          tinted: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final step in [
              (Icons.mark_email_unread_outlined, 'Open the email from ShopSphere', 'Check Spam or Promotions if you do not see it.'),
              (Icons.touch_app_outlined, 'Tap the link on this phone', 'ShopSphere opens and signs you in automatically.'),
              (Icons.timer_outlined, 'The link expires', 'If it has expired, send a new one below.'),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  IconBox(step.$1, background: Colors.white, size: 36),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(step.$2, style: t.titleSmall), Text(step.$3, style: t.bodySmall)])),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 20),
        ResendButton(onResend: () => ref.read(backendProvider).auth.resendEmailConfirmation(email)),
        const SizedBox(height: 6),
        Center(child: TextButton(onPressed: onContinue, child: const Text('Back to sign in'))),
      ],
    );
  }
}

/// Forgot password: sends a reset link. Opening it launches the app, which then shows [ResetPasswordScreen].
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _sent = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final ok = await runAction(context, () => ref.read(backendProvider).auth.sendPasswordReset(_email.text));
    if (mounted) {
      setState(() {
        _busy = false;
        if (ok) _sent = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return ResetLinkSentScreen(
        email: _email.text.trim(),
        onResend: () => ref.read(backendProvider).auth.sendPasswordReset(_email.text),
        onChangeEmail: () => setState(() => _sent = false),
        onBackToSignIn: widget.onDone,
      );
    }
    return AuthScaffold(title: 'Forgot password', subtitle: 'Enter the email you use for ShopSphere. We will send you a secure link to set a new password.', children: [
      Form(
        key: _form,
        child: TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          validator: Validators.email,
          onFieldSubmitted: (_) => _send(),
          decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
        ),
      ),
      const SizedBox(height: 20),
      AppButton(label: 'Send reset link', expand: true, loading: _busy, onPressed: _send),
      const SizedBox(height: 8),
      Center(child: TextButton(onPressed: widget.onDone, child: const Text('Back to sign in'))),
    ]);
  }
}

/// Shown after a reset link is sent: what to do next, resend with a cooldown, change email, back to sign in.
class ResetLinkSentScreen extends StatelessWidget {
  const ResetLinkSentScreen({super.key, required this.email, required this.onResend, required this.onChangeEmail, required this.onBackToSignIn});
  final String email;
  final Future<void> Function() onResend;
  final VoidCallback onChangeEmail;
  final VoidCallback onBackToSignIn;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AuthScaffold(
      title: 'Check your email',
      subtitle: 'If an account exists for this email, a password reset link is on its way.',
      children: [
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(28)),
            child: const Icon(Icons.mark_email_read_outlined, size: 44, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(999), border: Border.all(color: AppColors.divider)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.alternate_email_rounded, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Flexible(child: Text(email, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall)),
            ]),
          ),
        ),
        const SizedBox(height: 20),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (i, step) in const [
              ('Open your email', 'Look for "Reset your password" from ShopSphere. Check Spam or Promotions too.'),
              ('Tap the reset link on this phone', 'ShopSphere opens on the Set new password screen.'),
              ('Choose a new password', 'Then sign in with your new password.'),
            ].indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(step.$1, style: t.titleSmall), const SizedBox(height: 2), Text(step.$2, style: t.bodySmall)])),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Icon(Icons.lock_clock_outlined, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(child: Text('For your security the link works once and expires after a short time.', style: t.bodySmall)),
        ]),
        const SizedBox(height: 20),
        ResendButton(onResend: onResend, label: 'Resend link'),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          TextButton(onPressed: onChangeEmail, child: const Text('Use a different email')),
          TextButton(onPressed: onBackToSignIn, child: const Text('Back to sign in')),
        ]),
      ],
    );
  }
}

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, required this.onDone, this.title = 'Set a new password', this.signOutAfter = false});
  final VoidCallback onDone;
  final String title;

  /// After a reset link: sign out so the user signs in with the new password.
  final bool signOutAfter;
  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final ok = await runAction(context, () => ref.read(backendProvider).auth.updatePassword(_password.text), success: widget.signOutAfter ? null : 'Password updated');
    if (ok && widget.signOutAfter) {
      try {
        await ref.read(backendProvider).auth.signOut();
      } catch (_) {}
    }
    if (mounted) setState(() => _busy = false);
    if (ok) widget.onDone();
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
        title: widget.title,
        subtitle: widget.signOutAfter ? 'Choose a new password for your account. Use at least 8 characters with letters and a number.' : 'Use at least 8 characters with letters and a number.',
        children: [
          Form(
            key: _form,
            child: Column(children: [
              PasswordField(controller: _password, label: 'New password', validator: Validators.password, textInputAction: TextInputAction.next),
              const SizedBox(height: 14),
              PasswordField(controller: _confirm, label: 'Confirm new password', validator: (v) => v != _password.text ? 'Passwords do not match' : null),
            ]),
          ),
          const SizedBox(height: 20),
          AppButton(label: 'Save password', expand: true, loading: _busy, onPressed: _save),
        ],
      );
}

/// Account settings: email status, phone (from the profile, so edits show here immediately), password, sign out.
class AccountSecurityScreen extends ConsumerWidget {
  const AccountSecurityScreen({super.key, this.onEditProfile});
  final VoidCallback? onEditProfile;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final profile = ref.watch(profileProvider).value;
    final phone = (profile?.phone?.isNotEmpty == true ? profile!.phone : user?.phone) ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Account settings')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(profileProvider.future),
        child: ResponsiveCenter(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: Column(children: [
                InfoRow(icon: Icons.person_outline_rounded, title: profile?.fullName.isNotEmpty == true ? profile!.fullName : 'Name not set', subtitle: 'Name', onTap: onEditProfile),
                const Divider(),
                InfoRow(icon: Icons.mail_outline_rounded, title: user?.email ?? 'Not set', subtitle: 'Email', trailing: user?.emailConfirmed == true ? const AppBadge('Verified', tone: Tone.success) : const AppBadge('Unverified', tone: Tone.warning)),
                const Divider(),
                InfoRow(icon: Icons.phone_iphone_rounded, title: phone.isEmpty ? 'Add a phone number' : phone, subtitle: 'Phone', onTap: onEditProfile),
                const Divider(),
                InfoRow(icon: Icons.location_on_outlined, title: profile?.city ?? 'Not set', subtitle: 'City', onTap: onEditProfile),
              ]),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: InfoRow(
                icon: Icons.password_rounded,
                title: 'Change password',
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ResetPasswordScreen(title: 'Change password', onDone: () => Navigator.of(context).pop()))),
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: InfoRow(
                icon: Icons.logout_rounded,
                title: 'Sign out',
                tone: Tone.error,
                showChevron: false,
                onTap: () async {
                  final ok = await showAppDialog(context, title: 'Sign out?', message: 'You can sign in again any time.', icon: Icons.logout_rounded, confirmLabel: 'Sign out', cancelLabel: 'Cancel', destructive: true);
                  if (ok) await ref.read(backendProvider).auth.signOut();
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
