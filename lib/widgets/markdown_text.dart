import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// AI javoblari uchun yengil markdown ko'rsatuvchi (tashqi kutubxonasiz).
/// Qo'llab-quvvatlanadi: # sarlavhalar, **qalin**, *kursiv*, `kod`,
/// ```kod bloklari```, "- " va "1. " ro'yxatlar.
class MarkdownText extends StatelessWidget {
  const MarkdownText(this.text, {super.key, this.copiedLabel = '✓'});

  final String text;
  final String copiedLabel;

  static final _inlineRe = RegExp(r'(`[^`\n]+`)|(\*\*[^*\n]+\*\*)|(\*[^*\s\n][^*\n]*\*)');
  static final _headingRe = RegExp(r'^(#{1,6})\s+(.*)$');
  static final _bulletRe = RegExp(r'^(\s*)[-*•]\s+(.*)$');
  static final _numberRe = RegExp(r'^(\s*)(\d+)[.)]\s+(.*)$');

  List<InlineSpan> _inline(String s, TextStyle style) {
    final spans = <InlineSpan>[];
    var last = 0;
    for (final m in _inlineRe.allMatches(s)) {
      if (m.start > last) spans.add(TextSpan(text: s.substring(last, m.start), style: style));
      final t = m.group(0)!;
      if (m.group(1) != null) {
        spans.add(TextSpan(
          text: t.substring(1, t.length - 1),
          style: style.copyWith(fontFamily: 'monospace', backgroundColor: const Color(0x33888888)),
        ));
      } else if (m.group(2) != null) {
        spans.add(TextSpan(text: t.substring(2, t.length - 2), style: style.copyWith(fontWeight: FontWeight.w700)));
      } else {
        spans.add(TextSpan(text: t.substring(1, t.length - 1), style: style.copyWith(fontStyle: FontStyle.italic)));
      }
      last = m.end;
    }
    if (last < s.length) spans.add(TextSpan(text: s.substring(last), style: style));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      color: Theme.of(context).textTheme.bodyLarge?.color,
      fontSize: 15,
      height: 1.45,
    );
    final blocks = <Widget>[];
    final lines = text.replaceAll('\r\n', '\n').split('\n');

    var i = 0;
    while (i < lines.length) {
      final line = lines[i];

      // ```kod bloki```
      if (line.trimLeft().startsWith('```')) {
        final buf = <String>[];
        i++;
        while (i < lines.length && !lines[i].trimLeft().startsWith('```')) {
          buf.add(lines[i]);
          i++;
        }
        i++; // yopuvchi ```
        blocks.add(_CodeBlock(code: buf.join('\n'), copiedLabel: copiedLabel));
        continue;
      }

      if (line.trim().isEmpty) {
        blocks.add(const SizedBox(height: 6));
        i++;
        continue;
      }

      final h = _headingRe.firstMatch(line);
      if (h != null) {
        final level = h.group(1)!.length;
        final size = level == 1 ? 20.0 : (level == 2 ? 18.0 : 16.0);
        blocks.add(Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 2),
          child: Text.rich(TextSpan(
            children: _inline(h.group(2)!, base.copyWith(fontSize: size, fontWeight: FontWeight.w700)),
          )),
        ));
        i++;
        continue;
      }

      final b = _bulletRe.firstMatch(line);
      final n = b == null ? _numberRe.firstMatch(line) : null;
      if (b != null || n != null) {
        final indent = ((b ?? n)!.group(1)!.length ~/ 2) * 14.0;
        final marker = b != null ? '•' : '${n!.group(2)}.';
        final content = b != null ? b.group(2)! : n!.group(3)!;
        blocks.add(Padding(
          padding: EdgeInsets.only(left: indent, top: 2, bottom: 2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 24, child: Text(marker, style: base.copyWith(fontWeight: FontWeight.w700))),
            Expanded(child: Text.rich(TextSpan(children: _inline(content, base)))),
          ]),
        ));
        i++;
        continue;
      }

      blocks.add(Text.rich(TextSpan(children: _inline(line, base))));
      i++;
    }

    // Oxiridagi bo'sh joylarni olib tashlash
    while (blocks.isNotEmpty && blocks.last is SizedBox) {
      blocks.removeLast();
    }

    return SelectionArea(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: blocks),
    );
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({required this.code, required this.copiedLabel});

  final String code;
  final String copiedLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(color: const Color(0xFF0D0D14), borderRadius: BorderRadius.circular(12)),
      child: Stack(children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 12, 40, 12),
          child: Text(
            code,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.4, color: Color(0xFFE6E6F0)),
          ),
        ),
        Positioned(
          right: 0,
          top: 0,
          child: IconButton(
            icon: const Icon(Icons.copy_rounded, size: 16, color: Colors.white54),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(copiedLabel)));
            },
          ),
        ),
      ]),
    );
  }
}
