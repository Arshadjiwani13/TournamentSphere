import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors.dart';
import '../cubit/auth_cubit.dart';
import '../data/auth_repository.dart';
import 'profile_form.dart';

/// Phone OTP sign-in, then profile completion. Pops `true` once the player is
/// signed in with a complete profile.
class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  static Future<bool> open(BuildContext context) async =>
      await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const SignInPage())) ?? false;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  static final _mobile = RegExp(r'^[6-9]\d{9}$');

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  String get _e164 => '+91${_phone.text}';

  Future<void> _run(Future<void> Function() action) async {
    setState(() { _busy = true; _error = null; });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() => _run(() async {
        await context.read<AuthRepository>().sendOtp(_e164);
        if (mounted) setState(() => _codeSent = true);
      });

  Future<void> _verify() => _run(() async {
        final auth = context.read<AuthCubit>();
        await context.read<AuthRepository>().verifyOtp(_e164, _code.text);
        await auth.refresh();
      });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (a, b) => b.status == AuthStatus.signedIn,
      listener: (context, _) => Navigator.of(context).pop(true),
      builder: (context, auth) {
        final needsProfile = auth.status == AuthStatus.needsProfile;
        return Scaffold(
          appBar: AppBar(title: Text(needsProfile ? 'About you' : 'Sign in')),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: needsProfile ? _profileStep(auth) : _phoneSteps(context),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _profileStep(AuthState auth) => [
        Text('Almost there', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text('Organizers use these details to check which events you can enter.'),
        const SizedBox(height: 24),
        ProfileForm(initial: auth.profile),
      ];

  List<Widget> _phoneSteps(BuildContext context) {
    final theme = Theme.of(context);
    final err = _error == null
        ? const SizedBox.shrink()
        : Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)));
    if (!_codeSent) {
      return [
        Text('Sign in with your mobile number', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text("We'll send a 6-digit code by SMS. No password needed."),
        const SizedBox(height: 24),
        TextField(
          key: const Key('signin-phone'),
          controller: _phone,
          keyboardType: TextInputType.phone,
          autofocus: true,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
          decoration: const InputDecoration(prefixText: '+91 ', labelText: 'Mobile number', border: OutlineInputBorder()),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _mobile.hasMatch(_phone.text) && !_busy ? _send() : null,
        ),
        err,
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('signin-send'),
          onPressed: _mobile.hasMatch(_phone.text) && !_busy ? _send : null,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: Text(_busy ? 'Sending…' : 'Send code'),
        ),
      ];
    }
    return [
      Text('Enter the code', style: theme.textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text('Sent to +91 ${_phone.text.substring(0, 5)} ${_phone.text.substring(5)}'),
      const SizedBox(height: 24),
      TextField(
        key: const Key('signin-code'),
        controller: _code,
        keyboardType: TextInputType.number,
        autofocus: true,
        autofillHints: const [AutofillHints.oneTimeCode],
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        style: theme.textTheme.headlineSmall?.copyWith(letterSpacing: 8),
        decoration: const InputDecoration(labelText: '6-digit code', border: OutlineInputBorder()),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _code.text.length == 6 && !_busy ? _verify() : null,
      ),
      err,
      const SizedBox(height: 20),
      FilledButton(
        key: const Key('signin-verify'),
        onPressed: _code.text.length == 6 && !_busy ? _verify : null,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: Text(_busy ? 'Checking…' : 'Verify and sign in'),
      ),
      TextButton(
        onPressed: _busy ? null : () => setState(() { _codeSent = false; _code.clear(); _error = null; }),
        child: const Text('Change number'),
      ),
    ];
  }
}
