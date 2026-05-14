import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  User? _user;
  bool _loading = false;
  String? _error;
  bool _initialized = false;

  User? get user => _user;
  bool get loading => _loading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;
  bool get initialized => _initialized;

  Future<void> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('username');
    final userId = prefs.getInt('user_id');

    if (username != null && userId != null) {
      _user = User(userId: userId, username: username);
      _api.setUserId(userId);
      notifyListeners();
    }
    _initialized = true;
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _api.login(username, password);
      if (result['code'] == 200) {
        final userId = result['user_id'] as int? ?? 0;
        _user = User(userId: userId, username: username);
        _api.setUserId(userId);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('username', username);
        await prefs.setInt('user_id', userId);

        _loading = false;
        notifyListeners();
        return true;
      } else {
        _error = result['message'] ?? '登录失败';
        _loading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = '网络连接失败';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String username, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _api.register(username, password);
      if (result['code'] == 200) {
        _loading = false;
        notifyListeners();
        return true;
      } else {
        _error = result['message'] ?? '注册失败';
        _loading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = '网络连接失败';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _user = null;
    _api.setUserId(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('username');
    await prefs.remove('user_id');
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
