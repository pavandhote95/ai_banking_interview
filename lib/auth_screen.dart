import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'main.dart';

// Firebase > Authentication > Google > Web SDK configuration > Web client ID
const webClientId = '824530630515-92g1iug4r5tpc9hjpjsjr563rra94f01.apps.googleusercontent.com';
Future<void>? _googleReady;

Future<UserCredential> signInWithGoogle() async {
  final google = GoogleSignIn.instance;
  await (_googleReady ??= google.initialize(serverClientId: webClientId));
  final account = await google.authenticate();
  return FirebaseAuth.instance.signInWithCredential(
      GoogleAuthProvider.credential(idToken: account.authentication.idToken));
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false, _busy = false, _hide = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _show(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _run(Future<Object?> Function() task, [String? success]) async {
    setState(() => _busy = true);
    try {
      await task();
      if (mounted && success != null) _show(success);
    } on FirebaseAuthException catch (e) {
      if (mounted) _show(e.message ?? e.code);
    } on GoogleSignInException catch (e) {
      if (mounted) _show('Google sign-in failed: ${e.code.name} ${e.description ?? ''}');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _submit() {
    final email = _email.text.trim(), password = _password.text;
    if (email.isEmpty || password.length < 6) {
      return _show('Enter your email and a password of at least 6 characters');
    }
    final auth = FirebaseAuth.instance;
    _run(() => _register
        ? auth.createUserWithEmailAndPassword(email: email, password: password)
        : auth.signInWithEmailAndPassword(email: email, password: password));
  }

  Future<void> _forgotPassword() async {
    var email = _email.text.trim();
    final send = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Reset password'),
        content: TextFormField(
          initialValue: email,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          decoration: _field('Registered email', Icons.mail_outline),
          onChanged: (v) => email = v.trim(),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(dialog, true), child: const Text('Send link')),
        ],
      ),
    );
    if (send != true || !mounted) return;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return _show('Please enter a valid email');
    }
    await _run(
        () => FirebaseAuth.instance.sendPasswordResetEmail(email: email),
        'If this email is registered, a reset link has been sent. Check spam too.');
  }

  InputDecoration _field(String label, IconData icon, [Widget? suffix]) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: const EdgeInsets.fromLTRB(24, 48, 24, 48),
              decoration: const BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.only(bottomRight: Radius.circular(90)),
              ),
              child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.account_balance, color: marigold, size: 56),
                SizedBox(height: 14),
                Text('Bank Interview\nCoach',
                    style: TextStyle(
                        color: Colors.white, fontSize: 32, height: 1.15, fontWeight: FontWeight.w800)),
                SizedBox(height: 6),
                Text('Speak, practise and get ready', style: TextStyle(color: Colors.white70)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Log in')),
                    ButtonSegment(value: true, label: Text('Register')),
                  ],
                  selected: {_register},
                  onSelectionChanged: (v) => setState(() => _register = v.first),
                ),
                const SizedBox(height: 20),
                TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _field('Email', Icons.mail_outline)),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: _hide,
                  decoration: _field(
                    'Password',
                    Icons.lock_outline,
                    IconButton(
                      icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _hide = !_hide),
                    ),
                  ),
                ),
                if (!_register)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                        onPressed: _busy ? null : _forgotPassword,
                        child: const Text('Forgot password?')),
                  ),
                const SizedBox(height: 12),
                FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(_register ? 'Create account' : 'Log in')),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _run(signInWithGoogle),
                  icon: const Icon(Icons.account_circle),
                  label: const Text('Continue with Google'),
                ),
                if (_busy)
                  const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: LinearProgressIndicator(color: marigold)),
              ]),
            ),
          ]),
        ),
      );
}
