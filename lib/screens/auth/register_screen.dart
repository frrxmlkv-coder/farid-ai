import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/ui_utils.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/common.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _phoneRe = RegExp(r'^\+?\d{9,15}$');

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final settings = context.read<SettingsProvider>();
    final nav = Navigator.of(context);
    try {
      await context.read<AuthProvider>().register(
            email: _email.text.trim(),
            phone: _phone.text.replaceAll(RegExp(r'[\s\-()]'), ''),
            password: _password.text,
            fullName: _name.text.trim(),
            language: settings.lang,
          );
      // Muvaffaqiyatli: AuthGate bosh sahifaga o'tkazadi, bu ekranni yopamiz.
      nav.pop();
    } catch (e) {
      if (mounted) context.snack(context.errorText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('register'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: s.t('full_name'), prefixIcon: const Icon(Icons.badge_outlined)),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: s.t('email'), prefixIcon: const Icon(Icons.alternate_email)),
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty) return s.t('required');
                  return _emailRe.hasMatch(t) ? null : s.t('invalid_email');
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                    labelText: s.t('phone'), hintText: '+998 90 123 45 67', prefixIcon: const Icon(Icons.phone_outlined)),
                validator: (v) {
                  final t = (v ?? '').replaceAll(RegExp(r'[\s\-()]'), '');
                  if (t.isEmpty) return null;
                  return _phoneRe.hasMatch(t) ? null : s.t('required');
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: s.t('password'),
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) => (v == null || v.length < 8) ? s.t('password_min') : null,
              ),
              const SizedBox(height: 28),
              GradientButton(label: s.t('register'), loading: _loading, onPressed: _submit),
              const SizedBox(height: 12),
              TextButton(onPressed: () => Navigator.pop(context), child: Text(s.t('have_account'))),
            ]),
          ),
        ),
      ),
    );
  }
}
