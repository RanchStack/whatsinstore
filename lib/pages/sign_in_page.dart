import 'package:flutter/material.dart';
import 'package:whats_in_store_app/brand/logo.dart';
import 'package:whats_in_store_app/brand/splash/brand_splash.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/pages/reset_password_page.dart';
import 'package:whats_in_store_app/theme.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _controller = UserProfileController.instance;

  bool _isSignUp = false;
  bool _wantsOwner = false;
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      if (_isSignUp) {
        final ready = await _controller.signUp(
          email: email,
          password: password,
          displayName: _nameController.text.trim(),
          wantsOwner: _wantsOwner,
        );
        if (!ready && mounted) {
          setState(() {
            _info = 'Check your email to confirm your account, then sign in.';
            _isSignUp = false;
          });
        }
      } else {
        await _controller.signIn(email, password);
      }
      // AuthGate switches to the home page once a session exists.
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                    // The primary stacked logo, as the splash ends on it.
                    const SplashTarget(
                      child: SizedBox(height: 150, child: BrandLogo()),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'See what’s on the shelf before you go.'.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: AppText.caps(),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _isSignUp ? 'Create an account' : 'Sign in',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 24),
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (_info != null) ...[
                      Text(_info!),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      key: const ValueKey('email'),
                      controller: _emailController,
                      decoration: const InputDecoration(labelText: 'Email'),
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      validator:
                          (v) =>
                              v == null || !v.contains('@')
                                  ? 'Enter your email'
                                  : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('password'),
                      controller: _passwordController,
                      decoration: const InputDecoration(labelText: 'Password'),
                      obscureText: true,
                      autofillHints: [
                        _isSignUp
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      validator:
                          (v) =>
                              v == null || v.length < 8
                                  ? 'At least 8 characters'
                                  : null,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    if (!_isSignUp)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          key: const ValueKey('forgot_password'),
                          onPressed:
                              _busy
                                  ? null
                                  : () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder:
                                          (_) => ResetPasswordPage(
                                            initialEmail:
                                                _emailController.text.trim(),
                                          ),
                                    ),
                                  ),
                          child: const Text('Forgot password?'),
                        ),
                      ),
                    if (_isSignUp) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const ValueKey('display_name'),
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Name (shown to others)',
                        ),
                        maxLength: 60,
                      ),
                      CheckboxListTile(
                        key: const ValueKey('wants_owner'),
                        contentPadding: EdgeInsets.zero,
                        value: _wantsOwner,
                        onChanged:
                            (v) => setState(() => _wantsOwner = v ?? false),
                        title: const Text('I own or run a store'),
                        subtitle: const Text(
                          "You'll be able to claim your store and post updates.",
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _busy ? null : _submit,
                      child:
                          _busy
                              ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                              : Text(_isSignUp ? 'Create account' : 'Sign in'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed:
                          _busy
                              ? null
                              : () => setState(() {
                                _isSignUp = !_isSignUp;
                                _error = null;
                              }),
                      child: Text(
                        _isSignUp
                            ? 'Already have an account? Sign in'
                            : 'New here? Create an account',
                      ),
                    ),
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
