import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();

  factory AuthService() => _instance;

  AuthService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: 'http://127.0.0.1:8002/api/v1',
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final path = options.path;

          // Do not attach an old token to login or registration.
          final isPublicAuthRequest =
              path.endsWith('/auth/login') || path.endsWith('/auth/register');

          if (!isPublicAuthRequest) {
            final prefs = await SharedPreferences.getInstance();
            final token = prefs.getString('auth_token');

            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }

          handler.next(options);
        },
      ),
    );
  }

  late final Dio _dio;

  // LOGIN
  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _dio.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );

    final data = Map<String, dynamic>.from(response.data['data']);

    await _saveAuthData(data);

    return Map<String, dynamic>.from(data['user']);
  }

  // REGISTER
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? studentId,
  }) async {
    final response = await _dio.post(
      '/auth/register',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password,
        if (studentId != null && studentId.isNotEmpty) 'student_id': studentId,
      },
    );

    final data = Map<String, dynamic>.from(response.data['data']);

    await _saveAuthData(data);

    return Map<String, dynamic>.from(data['user']);
  }

  // GET CURRENT USER
  Future<Map<String, dynamic>> getMe() async {
    final response = await _dio.get('/auth/me');

    final user = Map<String, dynamic>.from(response.data['data']);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_data', jsonEncode(user));

    return user;
  }

  // LOGOUT
  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } catch (_) {
      // Continue logging out locally even if the API is unavailable.
    }

    await clearAuthData();
  }

  // UPDATE PROFILE
  Future<Map<String, dynamic>> updateProfile({
    String? name,
    String? studentId,
  }) async {
    final response = await _dio.put(
      '/auth/profile',
      data: {'name': ?name, 'student_id': ?studentId},
    );

    final user = Map<String, dynamic>.from(response.data['data']);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_data', jsonEncode(user));

    return user;
  }

  // GET CACHED USER
  Future<Map<String, dynamic>?> getCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');

    if (userData == null) return null;

    return Map<String, dynamic>.from(jsonDecode(userData));
  }

  // SAVE TOKEN AND USER DATA
  Future<void> _saveAuthData(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('auth_token', data['token'] as String);
    await prefs.setString('user_data', jsonEncode(data['user']));
  }

  // CLEAR AUTHENTICATION DATA
  Future<void> clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('auth_token');
    await prefs.remove('user_data');
  }
}
