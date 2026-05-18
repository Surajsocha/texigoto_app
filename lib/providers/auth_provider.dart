import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  bool _isLoading = false;
  bool _isAuthenticated = false;
  String? _errorMessage;
  Map<String, dynamic>? _user;

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get errorMessage => _errorMessage;
  Map<String, dynamic>? get user => _user;

  AuthProvider() {
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    final token = await ApiService.getToken();
    if (token != null) {
      _isAuthenticated = true;
      await fetchCurrentUser();
    }
    notifyListeners();
  }

  Future<void> fetchCurrentUser() async {
    try {
      final response = await ApiService.get('/api/auth/me/');
      if (response.statusCode == 200) {
        _user = jsonDecode(response.body);
        _isAuthenticated = true;
      } else {
        _isAuthenticated = false;
        await ApiService.removeToken();
      }
    } catch (e) {
      _isAuthenticated = false;
      await ApiService.removeToken();
    }
    notifyListeners();
  }

  Future<bool> login(String phone, String password) async {
    _setLoading(true);
    try {
      final response = await ApiService.post('/api/auth/login/', {
        'phone': phone,
        'password': password,
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data.containsKey('token')) {
            await ApiService.saveToken(data['token']); // adjust based on your backend response
            _isAuthenticated = true;
            await fetchCurrentUser();
            _setLoading(false);
            return true;
        } else if (data.containsKey('access')) {
            await ApiService.saveToken(data['access']); // If using SimpleJWT
            _isAuthenticated = true;
            await fetchCurrentUser();
            _setLoading(false);
            return true;
        }
      }
      final errData = jsonDecode(response.body);
      _errorMessage = errData['detail'] ?? errData['error'] ?? 'Login failed';
    } catch (e) {
      _errorMessage = 'Network error: $e';
    }
    _setLoading(false, clearError: false);
    return false;
  }

  Future<bool> register(String phone, String name, String password, String role) async {
    _setLoading(true);
    try {
      final response = await ApiService.post('/api/auth/register/', {
        'phone': phone,
        'name': name,
        'password': password,
        'role': role,
      });

      if (response.statusCode == 201 || response.statusCode == 200) {
        _setLoading(false);
        return await login(phone, password);
      }
      final errData = jsonDecode(response.body);
      _errorMessage = errData.toString();
    } catch (e) {
      _errorMessage = 'Network error: $e';
    }
    _setLoading(false, clearError: false);
    return false;
  }

  Future<void> logout() async {
    await ApiService.removeToken();
    _isAuthenticated = false;
    _user = null;
    notifyListeners();
  }

  void _setLoading(bool value, {bool clearError = true}) {
    _isLoading = value;
    if (clearError) {
      _errorMessage = null;
    }
    notifyListeners();
  }
}
