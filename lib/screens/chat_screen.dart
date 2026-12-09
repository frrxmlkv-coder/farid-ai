import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/features.dart';
import '../core/theme.dart';
import '../core/ui_utils.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../services/api_client.dart';
import '../widgets/common.dart';
import '../widgets/markdown_text.dart';

/// Barcha matnli funksiyalar uchun umumiy chat oynasi.
/// [feature] — backenddagi funksiya kodi (chat, writer, translator, ...).
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, this.feature = 'chat', this.conversationId, this.title});

  final String feature;
  final int? conversationId;
  final String? title;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessage> _messages = [];

  int? _conversationId;
  bool _sending = false;
  bool _loadingHistory = false;
  Object? _loadError;
  String _targetLang = translatorTargets[2];
  _PickedFile? _file;

  ApiClient get _api => context.read<ApiClient>();

  @override
  void initState() {
    super.initState();
    _conversationId = widget.conversationId;
    if (_conversationId != null) _loadHistory();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _loadingHistory = true;
      _loadError = null;
    });
    try {
      final msgs = await _api.conversationMessages(_conversationId!);
      if (!mounted) return;
      setState(() => _messages
        ..clear()
        ..addAll(msgs));
      _scrollToEnd();
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    } finally {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _pickFile(AppFeature f) async {
    final isPdf = f.fileType == 'pdf';
    final res = await FilePicker.platform.pickFiles(
      type: isPdf ? FileType.custom : FileType.image,
      allowedExtensions: isPdf ? const ['pdf'] : null,
      withData: true,
    );
    if (res == null || res.files.isEmpty || !mounted) return;
    final p = res.files.single;
    final bytes = p.bytes;
    if (bytes == null) return;
    if (bytes.length > 10 * 1024 * 1024) {
      context.snack(context.tr('file_too_big'));
      return;
    }
    final ext = (p.extension ?? '').toLowerCase();
    final mime = switch (ext) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      _ => 'image/jpeg',
    };
    setState(() => _file = _PickedFile(p.name, bytes, mime));
  }

  Future<void> _send([String? retryText]) async {
    final file = retryText == null ? _file : null;
    final text = (retryText ?? _input.text).trim();
    if (_sending || (text.isEmpty && file == null)) return;

    final f = featureByCode(widget.feature);
    if (f.fileType != null && file == null && _conversationId == null) {
      context.snack(context.tr('attach_first'));
      return;
    }
    final shown = file != null ? '📎 ${file.name}${text.isEmpty ? '' : '\n$text'}' : text;

    setState(() {
      if (retryText != null) _messages.removeWhere((m) => m.failed);
      _messages.add(ChatMessage(role: 'user', content: shown));
      _sending = true;
      if (retryText == null) _input.clear();
    });
    _scrollToEnd();

    final auth = context.read<AuthProvider>();
    final api = _api;
    try {
      final ChatReply r;
      if (file != null) {
        r = await api.sendFile(
          feature: widget.feature,
          bytes: file.bytes,
          filename: file.name,
          mime: file.mime,
          message: text,
          conversationId: _conversationId,
        );
      } else {
        r = await api.sendMessage(
          text,
          conversationId: _conversationId,
          feature: widget.feature,
          options: widget.feature == 'translator' ? {'target_lang': _targetLang} : const {},
        );
      }
      if (!mounted) return;
      _conversationId = r.conversationId;
      auth.setUsage(r.usage);
      setState(() {
        _messages.add(r.reply);
        if (file != null) _file = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.removeLast();
        if (file == null) {
          _messages.add(ChatMessage(role: 'user', content: text, failed: true));
        } else if (text.isNotEmpty) {
          _input.text = text; // fayl biriktirilgan holda qoladi — qayta yuborish mumkin
        }
      });
      context.snack(context.errorText(e));
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToEnd();
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 80,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final f = featureByCode(widget.feature);

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(gradient: AppColors.gradient, borderRadius: BorderRadius.circular(10)),
            child: Icon(f.icon, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(widget.title ?? s.t('f_${widget.feature}'), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ]),
        actions: [
          if (widget.feature == 'translator')
            PopupMenuButton<String>(
              tooltip: s.t('target_lang'),
              initialValue: _targetLang,
              onSelected: (v) => setState(() => _targetLang = v),
              itemBuilder: (_) => [for (final l in translatorTargets) PopupMenuItem(value: l, child: Text(l))],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  Text('→ $_targetLang', style: const TextStyle(fontWeight: FontWeight.w600)),
                  const Icon(Icons.arrow_drop_down),
                ]),
              ),
            ),
          if (_messages.isNotEmpty)
            IconButton(
              tooltip: s.t('new_chat'),
              icon: const Icon(Icons.add_comment_outlined),
              onPressed: _sending
                  ? null
                  : () => setState(() {
                        _messages.clear();
                        _conversationId = null;
                        _file = null;
                      }),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(child: _body(s, f)),
          if (_sending) const _TypingIndicator(),
          _InputBar(
            controller: _input,
            hint: s.t('type_message'),
            enabled: !_sending,
            onSend: () => _send(),
            showAttach: f.fileType != null,
            attachTooltip: f.fileType == 'pdf' ? s.t('attach_pdf') : s.t('attach_image'),
            onAttach: _sending ? null : () => _pickFile(f),
            attachedName: _file?.name,
            onRemoveAttachment: () => setState(() => _file = null),
          ),
        ]),
      ),
    );
  }

  Widget _body(SettingsProvider s, AppFeature f) {
    if (_loadingHistory) return const Center(child: CircularProgressIndicator());
    if (_loadError != null) {
      return ErrorRetry(message: context.errorText(_loadError!), retryLabel: s.t('retry'), onRetry: _loadHistory);
    }
    if (_messages.isEmpty) {
      final examples = examplesFor(s.lang, f.code);
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const FaridLogo(size: 64),
            const SizedBox(height: 16),
            Text(s.t('f_${f.code}'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(s.t('f_${f.code}_d'), style: TextStyle(color: Theme.of(context).hintColor)),
            if (examples.isNotEmpty) ...[
              const SizedBox(height: 28),
              Text(s.t('try_these'), style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
              const SizedBox(height: 10),
              for (final e in examples)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      _input.text = e;
                      _input.selection = TextSelection.collapsed(offset: e.length);
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.purple.withAlpha(90)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.auto_awesome, size: 16, color: AppColors.purple),
                        const SizedBox(width: 10),
                        Expanded(child: Text(e.trim(), style: const TextStyle(fontSize: 14))),
                      ]),
                    ),
                  ),
                ),
            ],
          ]),
        ),
      );
    }
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      itemCount: _messages.length,
      itemBuilder: (_, i) {
        final m = _messages[i];
        return _Bubble(
          message: m,
          retryLabel: s.t('retry'),
          copiedLabel: s.t('copied'),
          onRetry: m.failed ? () => _send(m.content) : null,
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.retryLabel, required this.copiedLabel, this.onRetry});

  final ChatMessage message;
  final String retryLabel;
  final String copiedLabel;
  final VoidCallback? onRetry;

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: message.content));
    context.snack(copiedLabel);
  }

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final theme = Theme.of(context);
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: isUser ? AppColors.gradient : null,
        color: isUser ? null : theme.cardTheme.color,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(isUser ? 18 : 4),
          bottomRight: Radius.circular(isUser ? 4 : 18),
        ),
      ),
      child: isUser
          ? Text(message.content, style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4))
          : MarkdownText(message.content, copiedLabel: copiedLabel),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 250),
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 12), child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onLongPress: isUser ? () => _copy(context) : null,
              child: Opacity(opacity: message.failed ? 0.6 : 1, child: bubble),
            ),
            if (!isUser)
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                tooltip: copiedLabel,
                icon: Icon(Icons.copy_rounded, color: theme.hintColor),
                onPressed: () => _copy(context),
              ),
            if (onRetry != null)
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 16, color: Colors.redAccent),
                label: Text(retryLabel, style: const TextStyle(color: Colors.redAccent)),
              ),
          ],
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Row(children: [
        for (var i = 0; i < 3; i++)
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final t = ((_c.value + i * 0.2) % 1.0);
              final scale = 0.6 + 0.4 * (1 - (t - 0.5).abs() * 2);
              return Container(
                margin: const EdgeInsets.only(right: 5),
                width: 8 * scale,
                height: 8 * scale,
                decoration: const BoxDecoration(color: AppColors.purple, shape: BoxShape.circle),
              );
            },
          ),
      ]),
    );
  }
}

class _PickedFile {
  const _PickedFile(this.name, this.bytes, this.mime);

  final String name;
  final Uint8List bytes;
  final String mime;
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.hint,
    required this.enabled,
    required this.onSend,
    this.showAttach = false,
    this.onAttach,
    this.attachTooltip,
    this.attachedName,
    this.onRemoveAttachment,
  });

  final TextEditingController controller;
  final String hint;
  final bool enabled;
  final VoidCallback onSend;
  final bool showAttach;
  final VoidCallback? onAttach;
  final String? attachTooltip;
  final String? attachedName;
  final VoidCallback? onRemoveAttachment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (attachedName != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InputChip(
              avatar: const Icon(Icons.attach_file, size: 18),
              label: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.6),
                child: Text(attachedName!, overflow: TextOverflow.ellipsis),
              ),
              onDeleted: enabled ? onRemoveAttachment : null,
            ),
          ),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (showAttach)
            IconButton(
              tooltip: attachTooltip,
              icon: const Icon(Icons.attach_file_rounded),
              color: AppColors.purple,
              onPressed: onAttach,
            ),
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 6,
              maxLength: 8000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: hint, counterText: ''),
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, __) {
              final active = enabled && (v.text.trim().isNotEmpty || attachedName != null);
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  gradient: active ? AppColors.gradient : null,
                  color: active ? null : Theme.of(context).disabledColor.withAlpha(40),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_upward_rounded),
                  color: Colors.white,
                  onPressed: active ? onSend : null,
                ),
              );
            },
          ),
        ]),
      ]),
    );
  }
}
