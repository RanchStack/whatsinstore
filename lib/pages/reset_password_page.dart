import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/theme.dart';

/// Forgot password, done entirely in the app: we email a 6-digit code, the
/// user types it with a new password, and they're signed in. No links to
/// open, so it works whichever device the email is read on.
class ResetPasswordPage extends StatefulWidget {
  final String initialEmail;
  const ResetPasswordPage({super.key, this.initialEmail = ''});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _controller = UserProfileController.instance;

  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() => _run(() async {
    await _controller.sendPasswordReset(_email.text.trim());
    if (mounted) setState(() => _codeSent = true);
  });

  Future<void> _reset() => _run(() async {
    await _controller.resetPassword(
      email: _email.text.trim(),
      code: _code.text.trim(),
      newPassword: _password.text,
    );
    if (!mounted) return;
    // Signed in now; the app's AuthGate shows the home page underneath.
    Navigator.of(context).pop();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Password updated.')));
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _codeSent
                          ? 'We emailed a 6-digit code to ${_email.text.trim()}. '
                              'Enter it with your new password.'
                          : "Enter your account's email and we'll send you a "
                              'code to reset your password.',
                      style: text.bodyMedium?.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(height: 20),
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      key: const ValueKey('reset_email'),
                      controller: _email,
                      enabled: !_codeSent,
                      decoration: const InputDecoration(labelText: 'Email'),
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      validator:
                          (v) =>
                              v == null || !v.contains('@')
                                  ? 'Enter your email'
                                  : null,
                      onFieldSubmitted: (_) => _codeSent ? null : _sendCode(),
                    ),
                    if (_codeSent) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const ValueKey('reset_code'),
                        controller: _code,
                        decoration: const InputDecoration(
                          labelText: '6-digit code',
                        ),
                        keyboardType: TextInputType.number,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        validator:
                            (v) =>
                                v == null ||
                                        !RegExp(r'^\d{6}$').hasMatch(v.trim())
                                    ? 'Enter the 6-digit code from the email'
                                    : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const ValueKey('reset_password'),
                        controller: _password,
                        decoration: const InputDecoration(
                          labelText: 'New password',
                        ),
                        obscureText: true,
                        autofillHints: const [AutofillHints.newPassword],
                        validator:
                            (v) =>
                                v == null || v.length < 8
                                    ? 'At least 8 characters'
                                    : null,
                        onFieldSubmitted: (_) => _reset(),
                      ),
                    ],
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed:
                          _busy ? null : (_codeSent ? _reset : _sendCode),
                      child:
                          _busy
                              ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                              : Text(
                                _codeSent ? 'Set new password' : 'Send code',
                              ),
                    ),
                    if (_codeSent) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _busy ? null : _sendCode,
                        child: const Text('Send a new code'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
