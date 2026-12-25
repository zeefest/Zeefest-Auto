import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../widgets/ui_3d.dart';
import 'home_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _api = TextEditingController();
  final _sbUrl = TextEditingController();
  final _sbAnon = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _isSignup = false;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  @override
  void dispose() {
    _api.dispose();
    _sbUrl.dispose();
    _sbAnon.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    _api.text = await ApiClient.storage.read(key: 'api') ?? '';
    _sbUrl.text = await ApiClient.storage.read(key: 'url') ?? '';
    _sbAnon.text = await ApiClient.storage.read(key: 'anon') ?? '';
    _email.text = await ApiClient.storage.read(key: 'email') ?? '';

    final refresh = await ApiClient.storage.read(key: 'refresh');
    if (refresh != null && _api.text.isNotEmpty && _sbUrl.text.isNotEmpty && _sbAnon.text.isNotEmpty) {
      try {
        ApiClient.init(backendUrl: _api.text, supabaseUrl: _sbUrl.text, supabaseAnon: _sbAnon.text);
        await ApiClient.db.auth.setSession(refresh);
        if (mounted) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeShell()));
        }
      } catch (_) {}
    }
  }

  Future<void> _submit() async {
    if (_api.text.trim().isEmpty || _sbUrl.text.trim().isEmpty || _sbAnon.text.trim().isEmpty) {
      ApiClient.toast(context, 'Backend URL, Supabase URL aur Anon Key darj karein.', isError: true);
      return;
    }
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      ApiClient.toast(context, 'Email aur Password likhein.', isError: true);
      return;
    }
    setState(() => _loading = true);
    try {
      ApiClient.init(backendUrl: _api.text, supabaseUrl: _sbUrl.text, supabaseAnon: _sbAnon.text);
      final res = _isSignup
          ? await ApiClient.db.auth.signUp(email: _email.text.trim(), password: _password.text)
          : await ApiClient.db.auth.signInWithPassword(email: _email.text.trim(), password: _password.text);
      if (res.session == null) {
        throw Exception('Account ban gaya! Email confirm karke dobara Log in karein.');
      }
      await ApiClient.saveConnectionMeta(
        backendUrl: _api.text,
        supabaseUrl: _sbUrl.text,
        supabaseAnon: _sbAnon.text,
        email: _email.text,
      );
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeShell()));
      }
    } catch (e) {
      ApiClient.toast(context, e, isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(color: AppTheme.purple.withOpacity(0.5), blurRadius: 28, offset: const Offset(0, 10)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Image.asset('assets/icon.png', fit: BoxFit.cover),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Auto System',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: -0.5),
            ),
            const Text(
              'FREE AI Content Automation • Multi-User',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 22),
            Card3D(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Apna Free Server Connect Karein', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 10),
                  TextField(controller: _api, decoration: const InputDecoration(labelText: 'Backend URL (Vercel)', prefixIcon: Icon(Icons.cloud_outlined))),
                  const SizedBox(height: 10),
                  TextField(controller: _sbUrl, decoration: const InputDecoration(labelText: 'Supabase Project URL', prefixIcon: Icon(Icons.storage_outlined))),
                  const SizedBox(height: 10),
                  TextField(controller: _sbAnon, obscureText: true, decoration: const InputDecoration(labelText: 'Supabase Anon Key', prefixIcon: Icon(Icons.vpn_key_outlined))),
                ],
              ),
            ),
            Card3D(
              child: Column(
                children: [
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline)),
                  ),
                  const SizedBox(height: 16),
                  GlowButton(
                    label: _isSignup ? 'Create Free Account' : 'Log In',
                    icon: _isSignup ? Icons.person_add_alt_1 : Icons.rocket_launch,
                    loading: _loading,
                    onPressed: _submit,
                  ),
                  TextButton(
                    onPressed: () => setState(() => _isSignup = !_isSignup),
                    child: Text(_isSignup ? 'Already have an account? Log in' : 'New user? Sign up free'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
