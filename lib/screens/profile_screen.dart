import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/strings.dart';
import '../core/ui_utils.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../services/api_client.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editName(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final ctrl = TextEditingController(text: auth.user?.fullName ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(context.tr('edit_profile')),
        content: TextField(controller: ctrl, autofocus: true, decoration: InputDecoration(labelText: context.tr('full_name'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(context.tr('cancel'))),
          TextButton(onPressed: () => Navigator.pop(c, ctrl.text.trim()), child: Text(context.tr('save'))),
        ],
      ),
    );
    if (name == null || !context.mounted) return;
    try {
      await auth.updateProfile(fullName: name);
      if (context.mounted) context.snack(context.tr('saved'));
    } catch (e) {
      if (context.mounted) context.snack(context.errorText(e));
    }
  }

  Future<void> _changeLang(BuildContext context, String lang) async {
    final settings = context.read<SettingsProvider>();
    final auth = context.read<AuthProvider>();
    await settings.setLang(lang);
    try {
      await auth.updateProfile(language: lang); // serverda ham saqlanadi
    } catch (_) {
      // Lokal til baribir o'zgardi; server keyingi safar yangilanadi.
    }
  }

  Future<void> _changePassword(BuildContext context) async {
    final ok = await showDialog<bool>(context: context, builder: (_) => const _ChangePasswordDialog());
    if (ok == true && context.mounted) context.snack(context.tr('saved'));
  }

  Future<void> _deleteAll(BuildContext context) async {
    if (!await context.confirm(context.tr('delete_all_q'), okLabel: context.tr('delete'))) return;
    if (!context.mounted) return;
    try {
      await context.read<ApiClient>().deleteAllConversations();
      if (context.mounted) context.snack(context.tr('saved'));
    } catch (e) {
      if (context.mounted) context.snack(context.errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final u = auth.user;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('profile'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const FaridLogo(size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u?.displayName ?? '—', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  if (u?.email != null) Text(u!.email!, style: TextStyle(color: Theme.of(context).hintColor)),
                  if (u?.phone != null) Text(u!.phone!, style: TextStyle(color: Theme.of(context).hintColor)),
                  const SizedBox(height: 4),
                  Text('${s.t('plan')}: ${s.t((u?.isPremium ?? false) ? 'plan_premium' : 'plan_free')}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ]),
              ),
              IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editName(context)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(s.t('language')),
              trailing: DropdownButton<String>(
                value: s.lang,
                underline: const SizedBox.shrink(),
                onChanged: (v) => v == null ? null : _changeLang(context, v),
                items: [
                  for (final c in S.supported) DropdownMenuItem(value: c, child: Text(S.languageNames[c]!)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode_outlined),
              title: Text(s.t('theme')),
              trailing: DropdownButton<ThemeMode>(
                value: s.themeMode,
                underline: const SizedBox.shrink(),
                onChanged: (v) => v == null ? null : s.setThemeMode(v),
                items: [
                  DropdownMenuItem(value: ThemeMode.system, child: Text(s.t('theme_system'))),
                  DropdownMenuItem(value: ThemeMode.dark, child: Text(s.t('theme_dark'))),
                  DropdownMenuItem(value: ThemeMode.light, child: Text(s.t('theme_light'))),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.password),
              title: Text(s.t('change_password')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _changePassword(context),
            ),
            ListTile(
              leading: const Icon(Icons.delete_sweep_outlined),
              title: Text(s.t('delete_all')),
              onTap: () => _deleteAll(context),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: Text(s.t('logout'), style: const TextStyle(color: Colors.redAccent)),
            onTap: () async {
              if (await context.confirm('${s.t('logout')}?', okLabel: s.t('logout')) && context.mounted) {
                await context.read<AuthProvider>().logout();
              }
            },
          ),
        ),
      ]),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<ApiClient>().changePassword(_old.text, _new.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = context.errorText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    return AlertDialog(
      title: Text(s.t('change_password')),
      content: Form(
        key: _form,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(
            controller: _old,
            obscureText: true,
            decoration: InputDecoration(labelText: s.t('old_password')),
            validator: (v) => (v == null || v.isEmpty) ? s.t('required') : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _new,
            obscureText: true,
            decoration: InputDecoration(labelText: s.t('new_password')),
            validator: (v) => (v == null || v.length < 8) ? s.t('password_min') : null,
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: _loading ? null : () => Navigator.pop(context, false), child: Text(s.t('cancel'))),
        TextButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(s.t('save')),
        ),
      ],
    );
  }
}
