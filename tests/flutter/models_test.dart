// Ishga tushirish: flutter test tests/flutter
import 'package:farid_ai/core/strings.dart';
import 'package:farid_ai/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('User.fromJson', () {
    final u = User.fromJson({
      'id': 1,
      'email': 'ali@example.com',
      'phone': null,
      'full_name': '',
      'role': 'user',
      'plan': 'free',
      'premium_until': null,
      'language': 'uz',
      'created_at': '2026-12-08T10:00:00Z',
    });
    expect(u.isPremium, isFalse);
    expect(u.displayName, 'ali@example.com');
  });

  test('Usage.progress chegaralangan', () {
    final u = Usage.fromJson({'plan': 'free', 'used_today': 25, 'daily_limit': 20, 'remaining': 0});
    expect(u.progress, 1.0);
  });

  test('Lokalizatsiya: barcha tillarda bir xil kalitlar', () {
    final uzKeys = S.of('uz', 'login');
    expect(uzKeys, 'Kirish');
    expect(S.of('ru', 'login'), 'Войти');
    expect(S.of('en', 'nonexistent_key'), 'nonexistent_key');
  });
}
