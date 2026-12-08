import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_client.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  AuthProvider(this.api) {
    api.onSessionExpired = _onExpired;
  }

  final ApiClient api;
  AuthStatus status = AuthStatus.unknown;
  User? user;
  Usage? usage;

  /// Ilova ochilganda: saqlangan sessiya bo'lsa — profilni yuklaydi.
  Future<void> bootstrap() async {
    if (!await api.hasSession()) {
      _set(AuthStatus.unauthenticated);
      return;
    }
    try {
      await refreshMe();
      _set(AuthStatus.authenticated);
    } on ApiException catch (e) {
      // Tarmoq yo'q bo'lsa ham sessiyani saqlab qolamiz — keyin qayta urinadi.
      if (e.code == 'network' || e.code == 'timeout') {
        _set(AuthStatus.authenticated);
      } else {
        await api.logout();
        _set(AuthStatus.unauthenticated);
      }
    }
  }

  Future<void> login(String login, String password) async {
    await api.login(login, password);
    await refreshMe();
    _set(AuthStatus.authenticated);
  }

  Future<void> register({String? email, String? phone, required String password, String fullName = '', String language = 'uz'}) async {
    await api.register(email: email, phone: phone, password: password, fullName: fullName, language: language);
    await refreshMe();
    _set(AuthStatus.authenticated);
  }

  Future<void> refreshMe() async {
    user = await api.me();
    usage = await api.usage();
    notifyListeners();
  }

  Future<void> refreshUsage() async {
    try {
      usage = await api.usage();
      notifyListeners();
    } on ApiException {
      // Dashboard'da eski qiymat qoladi.
    }
  }

  void setUsage(Usage u) {
    usage = u;
    notifyListeners();
  }

  Future<void> updateProfile({String? fullName, String? language}) async {
    user = await api.updateMe(fullName: fullName, language: language);
    notifyListeners();
  }

  Future<void> logout() async {
    await api.logout();
    user = null;
    usage = null;
    _set(AuthStatus.unauthenticated);
  }

  void _onExpired() {
    user = null;
    usage = null;
    _set(AuthStatus.unauthenticated);
  }

  void _set(AuthStatus s) {
    status = s;
    notifyListeners();
  }
}
