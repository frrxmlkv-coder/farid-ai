import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../services/api_client.dart';

extension Tr on BuildContext {
  /// Joriy tildagi matn: context.tr('login')
  String tr(String key) => read<SettingsProvider>().t(key);

  void snack(String text) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// Xatoni foydalanuvchiga tushunarli matnga aylantiradi.
  String errorText(Object e) {
    if (e is ApiException) {
      if (e.message != null && e.message!.isNotEmpty) return e.message!;
      return tr(e.code == 'http' ? 'server' : e.code);
    }
    return tr('server');
  }

  Future<bool> confirm(String text, {String? okLabel}) async {
    final r = await showDialog<bool>(
      context: this,
      builder: (c) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
            onPressed: () => Navigator.pop(c, true),
            child: Text(okLabel ?? tr('ok')),
          ),
        ],
      ),
    );
    return r ?? false;
  }
}
