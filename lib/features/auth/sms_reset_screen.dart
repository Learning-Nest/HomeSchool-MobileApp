import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:homeschooling/core/validators.dart';
import 'package:homeschooling/features/common/state_views.dart';
import 'package:homeschooling/state/auth_providers.dart';
import 'package:homeschooling/state/router_guard.dart';
import 'package:homeschooling/strings.dart';

enum _Step { details, code, done }

/// Password reset with a code texted to the number verified for the account. The server never says whether the
/// details matched, so the code step is always shown. The parent PIN is not affected.
class SmsResetScreen extends ConsumerStatefulWidget {
  const SmsResetScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  ConsumerState<SmsResetScreen> createState() => _SmsResetScreenState();
}

class _SmsResetScreenState extends ConsumerState<SmsResetScreen> {
  final GlobalKey<FormState> _detailsKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _codeKey = GlobalKey<FormState>();
  late final TextEditingController _email = TextEditingController(text: widget.initialEmail ?? '');
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _code = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  _Step _step = _Step.details;
  String? _resetId;
  String? _devCode;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (mounted) ref.read(authProvider.notifier).clearError();
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!(_detailsKey.currentState?.validate() ?? false)) return;
    final ({String resetId, String? devCode})? started = await ref
        .read(authProvider.notifier)
        .startSmsReset(email: _email.text, phone: Validators.normalizePhone(_phone.text)!);
    if (!mounted || started == null) return;
    setState(() {
      _resetId = started.resetId;
      _devCode = started.devCode;
      _step = _Step.code;
    });
  }

  Future<void> _save() async {
    if (!(_codeKey.currentState?.validate() ?? false)) return;
    final bool ok = await ref
        .read(authProvider.notifier)
        .confirmSmsReset(resetId: _resetId!, code: _code.text.trim(), newPassword: _password.text);
    if (mounted && ok) setState(() => _step = _Step.done);
  }

  void _startAgain() {
    ref.read(authProvider.notifier).clearError();
    _code.clear();
    setState(() => _step = _Step.details);
  }

  @override
  Widget build(BuildContext context) {
    final AuthState auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text(Str.forgotPasswordTitle),
        leading: BackButton(onPressed: () => context.go(Routes.login)),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: switch (_step) {
                _Step.details => _details(auth),
                _Step.code => _enterCode(context, auth),
                _Step.done => _done(context),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _details(AuthState auth) {
    return Form(
      key: _detailsKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text(Str.smsResetIntro),
          const SizedBox(height: 16),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const <String>[AutofillHints.email],
            decoration: const InputDecoration(labelText: Str.emailLabel),
            validator: (String? v) => Validators.isEmail(v ?? '') ? null : Str.invalidEmail,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: Str.guardianPhoneLabel),
            validator: (String? v) => Validators.normalizePhone(v ?? '') == null ? Str.guardianInvalidPhone : null,
          ),
          ..._error(auth),
          const SizedBox(height: 20),
          FilledButton(onPressed: auth.busy ? null : _send, child: _label(auth, Str.smsResetSend)),
        ],
      ),
    );
  }

  Widget _enterCode(BuildContext context, AuthState auth) {
    return Form(
      key: _codeKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text(Str.smsResetCodeIntro),
          const SizedBox(height: 16),
          TextFormField(
            controller: _code,
            keyboardType: TextInputType.number,
            maxLength: 6,
            autofillHints: const <String>[AutofillHints.oneTimeCode],
            decoration: const InputDecoration(labelText: Str.guardianCodeLabel),
            validator: (String? v) => Validators.isOtp((v ?? '').trim()) ? null : Str.smsResetInvalidCode,
          ),
          if (_devCode != null) Text('${Str.guardianDevCodeNotice} $_devCode'),
          TextFormField(
            controller: _password,
            obscureText: true,
            autofillHints: const <String>[AutofillHints.newPassword],
            decoration: const InputDecoration(labelText: Str.newPasswordLabel),
            validator: (String? v) => Validators.isPassword(v ?? '') ? null : Str.invalidPassword,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirm,
            obscureText: true,
            decoration: const InputDecoration(labelText: Str.confirmPasswordLabel),
            validator: (String? v) => v == _password.text ? null : Str.passwordsDoNotMatch,
          ),
          ..._error(auth),
          const SizedBox(height: 20),
          FilledButton(onPressed: auth.busy ? null : _save, child: _label(auth, Str.smsResetConfirm)),
          TextButton(onPressed: auth.busy ? null : _startAgain, child: const Text(Str.smsResetResend)),
        ],
      ),
    );
  }

  Widget _done(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(Icons.check_circle_outline, size: 48, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 16),
        Text(Str.smsResetDoneTitle, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        const Text(Str.smsResetDoneBody, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(onPressed: () => context.go(Routes.login), child: const Text(Str.backToSignIn)),
      ],
    );
  }

  List<Widget> _error(AuthState auth) {
    if (auth.error == null) return const <Widget>[];
    return <Widget>[
      const SizedBox(height: 12),
      Text(errorText(auth.error!), style: TextStyle(color: Theme.of(context).colorScheme.error)),
    ];
  }

  Widget _label(AuthState auth, String text) {
    if (!auth.busy) return Text(text);
    return const SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
    );
  }
}
