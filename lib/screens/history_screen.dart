import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/features.dart';
import '../core/theme.dart';
import '../core/ui_utils.dart';
import '../models/models.dart';
import '../providers/settings_provider.dart';
import '../services/api_client.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<Conversation>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<ApiClient>().conversations();
  }

  Future<void> _reload() async {
    final f = context.read<ApiClient>().conversations();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {
      // xato FutureBuilder'da ko'rsatiladi
    }
  }

  Future<void> _delete(Conversation c) async {
    if (!await context.confirm(context.tr('delete_chat_q'), okLabel: context.tr('delete'))) return;
    if (!mounted) return;
    try {
      await context.read<ApiClient>().deleteConversation(c.id);
      await _reload();
    } catch (e) {
      if (mounted) context.snack(context.errorText(e));
    }
  }

  String _fmt(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year}  ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('history'))),
      body: FutureBuilder<List<Conversation>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ErrorRetry(message: context.errorText(snap.error!), retryLabel: s.t('retry'), onRetry: _reload);
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return RefreshIndicator(
              onRefresh: _reload,
              child: ListView(children: [
                const SizedBox(height: 160),
                Icon(Icons.forum_outlined, size: 56, color: Theme.of(context).hintColor),
                const SizedBox(height: 12),
                Text(s.t('empty_history'), textAlign: TextAlign.center),
              ]),
            );
          }
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final c = items[i];
                final f = featureByCode(c.feature);
                return Dismissible(
                  key: ValueKey(c.id),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) async {
                    await _delete(c);
                    return false; // ro'yxat _reload orqali yangilanadi
                  },
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(16)),
                    child: const Icon(Icons.delete_outline, color: Colors.white),
                  ),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      leading: CircleAvatar(
                        backgroundColor: AppColors.purple.withAlpha(40),
                        child: Icon(f.icon, color: AppColors.purple, size: 20),
                      ),
                      title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${s.t('f_${c.feature}')} · ${_fmt(c.updatedAt)}',
                          style: const TextStyle(fontSize: 12)),
                      trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(c)),
                      onTap: () async {
                        await Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => ChatScreen(feature: c.feature, conversationId: c.id, title: c.title),
                        ));
                        if (mounted) _reload();
                      },
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
