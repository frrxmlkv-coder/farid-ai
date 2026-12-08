DateTime _date(dynamic v) => DateTime.tryParse(v?.toString() ?? '')?.toLocal() ?? DateTime.now();

class User {
  final int id;
  final String? email;
  final String? phone;
  final String fullName;
  final String role;
  final String plan;
  final DateTime? premiumUntil;
  final String language;

  User({
    required this.id,
    this.email,
    this.phone,
    required this.fullName,
    required this.role,
    required this.plan,
    this.premiumUntil,
    required this.language,
  });

  bool get isPremium => plan == 'premium';
  String get displayName =>
      fullName.isNotEmpty ? fullName : (email ?? phone ?? 'Farid AI');

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'] as int,
        email: j['email'] as String?,
        phone: j['phone'] as String?,
        fullName: (j['full_name'] ?? '') as String,
        role: (j['role'] ?? 'user') as String,
        plan: (j['plan'] ?? 'free') as String,
        premiumUntil: j['premium_until'] == null ? null : _date(j['premium_until']),
        language: (j['language'] ?? 'uz') as String,
      );
}

class Usage {
  final String plan;
  final int usedToday;
  final int dailyLimit;
  final int remaining;

  Usage({required this.plan, required this.usedToday, required this.dailyLimit, required this.remaining});

  double get progress => dailyLimit == 0 ? 1 : (usedToday / dailyLimit).clamp(0, 1).toDouble();

  factory Usage.fromJson(Map<String, dynamic> j) => Usage(
        plan: j['plan'] as String,
        usedToday: j['used_today'] as int,
        dailyLimit: j['daily_limit'] as int,
        remaining: j['remaining'] as int,
      );
}

class ChatMessage {
  final int? id;
  final String role; // user | assistant
  final String content;
  final DateTime createdAt;
  final bool failed;

  ChatMessage({this.id, required this.role, required this.content, DateTime? createdAt, this.failed = false})
      : createdAt = createdAt ?? DateTime.now();

  bool get isUser => role == 'user';

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as int?,
        role: j['role'] as String,
        content: j['content'] as String,
        createdAt: _date(j['created_at']),
      );
}

class Conversation {
  final int id;
  final String title;
  final String feature;
  final DateTime updatedAt;

  Conversation({required this.id, required this.title, required this.feature, required this.updatedAt});

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        id: j['id'] as int,
        title: j['title'] as String,
        feature: j['feature'] as String,
        updatedAt: _date(j['updated_at']),
      );
}

class Plan {
  final String code;
  final String name;
  final int dailyLimit;
  final List<String> features;
  final int priceUzs;

  Plan({required this.code, required this.name, required this.dailyLimit, required this.features, required this.priceUzs});

  factory Plan.fromJson(Map<String, dynamic> j) => Plan(
        code: j['code'] as String,
        name: j['name'] as String,
        dailyLimit: j['daily_limit'] as int,
        features: (j['features'] as List).map((e) => e.toString()).toList(),
        priceUzs: j['price_uzs'] as int,
      );
}

class ChatReply {
  final int conversationId;
  final ChatMessage reply;
  final Usage usage;

  ChatReply({required this.conversationId, required this.reply, required this.usage});

  factory ChatReply.fromJson(Map<String, dynamic> j) => ChatReply(
        conversationId: j['conversation_id'] as int,
        reply: ChatMessage.fromJson(j['reply'] as Map<String, dynamic>),
        usage: Usage.fromJson(j['usage'] as Map<String, dynamic>),
      );
}
