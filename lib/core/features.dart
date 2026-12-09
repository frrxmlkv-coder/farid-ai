import 'package:flutter/material.dart';

/// Dashboard'dagi 12 ta funksiya.
/// [available] = true bo'lsa — bo'lim to'liq ishlaydi (backend + UI).
/// false bo'lsa — "Tez kunda" sifatida ko'rsatiladi, soxta ekran ochilmaydi.
class AppFeature {
  final String code;
  final IconData icon;
  final bool available;
  final bool premium;
  /// Fayl biriktiriladigan bo'limlar: 'pdf' yoki 'image'. Boshqalarida null.
  final String? fileType;

  const AppFeature(this.code, this.icon, {this.available = true, this.premium = false, this.fileType});
}

const appFeatures = <AppFeature>[
  AppFeature('chat', Icons.chat_bubble_rounded),
  AppFeature('writer', Icons.edit_note_rounded),
  AppFeature('translator', Icons.translate_rounded),
  AppFeature('image', Icons.auto_awesome_rounded, available: false, premium: true),
  AppFeature('photo', Icons.photo_filter_rounded, premium: true, fileType: 'image'),
  AppFeature('voice', Icons.graphic_eq_rounded, available: false, premium: true),
  AppFeature('assistant', Icons.event_note_rounded),
  AppFeature('coding', Icons.code_rounded),
  AppFeature('math', Icons.functions_rounded),
  AppFeature('learning', Icons.school_rounded),
  AppFeature('pdf', Icons.picture_as_pdf_rounded, premium: true, fileType: 'pdf'),
  AppFeature('summarizer', Icons.short_text_rounded),
];

AppFeature featureByCode(String code) =>
    appFeatures.firstWhere((f) => f.code == code, orElse: () => appFeatures.first);

/// Bo'sh chat oynasida ko'rsatiladigan namuna so'rovlar: [til][funksiya].
const examplePrompts = <String, Map<String, List<String>>>{
  'uz': {
    'chat': ["O'zbekistonning eng qadimiy shaharlari qaysilar?", 'Menga bugun kayfiyat beradigan maslahat ber', 'Sun\'iy intellekt qanday ishlaydi?'],
    'writer': ['Ishga kirish uchun ariza yozib ber', "Do'stimga tug'ilgan kun tabrigi yoz", 'Instagram uchun mahsulot tavsifi yoz'],
    'translator': ['Assalomu alaykum, qalaysiz?', 'Ertaga soat 10 da uchrashamiz', 'Bu kitob juda qiziqarli ekan'],
    'summarizer': ["Quyidagi matnni 3 jumlada qisqartir: ", "Maqolaning asosiy fikrlarini ro'yxat qilib ber: "],
    'assistant': ['Ertangi kunim uchun reja tuz', "Haftalik oziq-ovqat ro'yxatini tuz", 'Vaqtni qanday to\'g\'ri taqsimlash mumkin?'],
    'coding': ['Python\'da ro\'yxatni saralash kodini yoz', 'Flutter\'da tugma qanday yasaladi?', 'Bu xatoni tushuntir: IndexError'],
    'math': ['2x + 5 = 17 tenglamani yech', "Uchburchak yuzi qanday topiladi?", '15% chegirma bilan 240 000 so\'m qancha bo\'ladi?'],
    'pdf': ['Hujjatning asosiy fikrlarini ro\'yxat qilib ber', 'Bu shartnomadagi muhim muddatlar qaysilar?', 'Hujjatni 5 jumlada qisqartir'],
    'photo': ['Bu rasmda nima bor?', 'Rasmdagi matnni o\'qib ber', 'Bu qanday o\'simlik?'],
    'learning': ['Fotosintezni oddiy tilda tushuntir', 'Ingliz tilida Present Simple qachon ishlatiladi?', 'Amir Temur haqida qisqa dars'],
  },
  'ru': {
    'chat': ['Какие самые древние города Узбекистана?', 'Дай совет для хорошего настроения', 'Как работает искусственный интеллект?'],
    'writer': ['Напиши заявление о приёме на работу', 'Напиши поздравление с днём рождения другу', 'Напиши описание товара для Instagram'],
    'translator': ['Здравствуйте, как дела?', 'Встретимся завтра в 10 часов', 'Эта книга очень интересная'],
    'summarizer': ['Сократи текст до 3 предложений: ', 'Выдели главные мысли статьи списком: '],
    'assistant': ['Составь план на завтра', 'Составь список продуктов на неделю', 'Как правильно распределять время?'],
    'coding': ['Напиши код сортировки списка на Python', 'Как сделать кнопку во Flutter?', 'Объясни ошибку: IndexError'],
    'math': ['Реши уравнение 2x + 5 = 17', 'Как найти площадь треугольника?', 'Сколько будет 240 000 сум со скидкой 15%?'],
    'pdf': ['Перечисли главные мысли документа', 'Какие важные сроки в этом договоре?', 'Сократи документ до 5 предложений'],
    'photo': ['Что на этой фотографии?', 'Прочитай текст на фото', 'Что это за растение?'],
    'learning': ['Объясни фотосинтез простыми словами', 'Когда используется Present Simple?', 'Короткий урок об Амире Темуре'],
  },
  'en': {
    'chat': ['What are the oldest cities in Uzbekistan?', 'Give me a tip to lift my mood', 'How does artificial intelligence work?'],
    'writer': ['Write a job application letter', 'Write a birthday message for a friend', 'Write an Instagram product description'],
    'translator': ['Hello, how are you?', "Let's meet tomorrow at 10", 'This book is very interesting'],
    'summarizer': ['Summarize this text in 3 sentences: ', 'List the main ideas of this article: '],
    'assistant': ['Plan my day for tomorrow', 'Make a weekly grocery list', 'How can I manage my time better?'],
    'coding': ['Write Python code to sort a list', 'How do I make a button in Flutter?', 'Explain this error: IndexError'],
    'math': ['Solve 2x + 5 = 17', 'How do I find the area of a triangle?', 'What is 240,000 with a 15% discount?'],
    'pdf': ['List the main ideas of the document', 'What are the key deadlines in this contract?', 'Summarize the document in 5 sentences'],
    'photo': ['What is in this photo?', 'Read the text in this image', 'What plant is this?'],
    'learning': ['Explain photosynthesis simply', 'When is Present Simple used?', 'A short lesson about Amir Temur'],
  },
};

List<String> examplesFor(String lang, String feature) =>
    examplePrompts[lang]?[feature] ?? examplePrompts['uz']?[feature] ?? const [];

const translatorTargets =["O'zbek", 'Русский', 'English', 'Türkçe', 'Deutsch', '中文', 'العربية'];
