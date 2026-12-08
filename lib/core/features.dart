import 'package:flutter/material.dart';

/// Dashboard'dagi 12 ta funksiya.
/// [available] = true bo'lsa — bo'lim to'liq ishlaydi (backend + UI).
/// false bo'lsa — "Tez kunda" sifatida ko'rsatiladi, soxta ekran ochilmaydi.
class AppFeature {
  final String code;
  final IconData icon;
  final bool available;
  final bool premium;

  const AppFeature(this.code, this.icon, {this.available = true, this.premium = false});
}

const appFeatures = <AppFeature>[
  AppFeature('chat', Icons.chat_bubble_rounded),
  AppFeature('writer', Icons.edit_note_rounded),
  AppFeature('translator', Icons.translate_rounded),
  AppFeature('image', Icons.auto_awesome_rounded, available: false, premium: true),
  AppFeature('photo', Icons.photo_filter_rounded, available: false, premium: true),
  AppFeature('voice', Icons.graphic_eq_rounded, available: false, premium: true),
  AppFeature('assistant', Icons.event_note_rounded),
  AppFeature('coding', Icons.code_rounded),
  AppFeature('math', Icons.functions_rounded),
  AppFeature('learning', Icons.school_rounded),
  AppFeature('pdf', Icons.picture_as_pdf_rounded, available: false, premium: true),
  AppFeature('summarizer', Icons.short_text_rounded),
];

AppFeature featureByCode(String code) =>
    appFeatures.firstWhere((f) => f.code == code, orElse: () => appFeatures.first);

const translatorTargets = ["O'zbek", 'Русский', 'English', 'Türkçe', 'Deutsch', '中文', 'العربية'];
