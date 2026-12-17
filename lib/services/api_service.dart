import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/event.dart';
import '../models/schedule.dart';
import '../models/student.dart';

class ApiException implements Exception {
  final String message;

  ApiException(this.message);
}

class ApiService {
  static final ApiService _instance = ApiService._internal();

  factory ApiService() => _instance;

  ApiService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: 'https://campusconnect-api-8eyg.onrender.com',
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
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('auth_token');

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          handler.next(options);
        },
      ),
    );
  }

  late final Dio _dio;

  // HEALTH
  Future<Map<String, dynamic>> checkHealth() async {
    final response = await _dio.get('/health');
    return Map<String, dynamic>.from(response.data);
  }

  // ANNOUNCEMENTS
  Future<List<dynamic>> getAnnouncements() async {
    final response = await _dio.get('/announcements');
    return response.data['data'] as List<dynamic>;
  }

  // PROFILE
  Future<Map<String, dynamic>> getProfile() async {
    final response = await _dio.get('/auth/me');
    return Map<String, dynamic>.from(response.data['data']);
  }

  // LOGIN
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        data: {'email': email, 'password': password},
      );

      final data = Map<String, dynamic>.from(response.data['data']);
      final token = data['token'] as String;

      await saveToken(token);

      return Map<String, dynamic>.from(data['user']);
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;

      if (statusCode == 401) {
        throw ApiException('Invalid email or password.');
      }

      if (statusCode == 422) {
        throw ApiException('Please check your email and password.');
      }

      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError) {
        throw ApiException(
          'Unable to connect to the server. Please try again.',
        );
      }

      throw ApiException('Login failed. Please try again.');
    }
  }

  // SAVE TOKEN
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  // REMOVE TOKEN
  Future<void> removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  // EVENTS
  Future<List<Event>> getEvents({String? category, String? status}) async {
    final params = <String, dynamic>{};

    if (category != null) params['category'] = category;
    if (status != null) params['status'] = status;

    final response = await _dio.get('/events', queryParameters: params);

    return (response.data['data'] as List)
        .map((j) => Event.fromJson(j))
        .toList();
  }

  Future<Map<String, dynamic>> rsvpToEvent(int eventId) async {
    final response = await _dio.post('/events/$eventId/rsvp');
    return response.data['data'] as Map<String, dynamic>;
  }

  // SCHEDULE
  Future<ScheduleData> getSchedule() async {
    final response = await _dio.get('/schedules');
    return ScheduleData.fromJson(response.data['data']);
  }

  // NOTIFICATIONS
  Future<Map<String, dynamic>> getNotifications({
    bool unreadOnly = false,
    String? type,
  }) async {
    final params = <String, dynamic>{};

    if (unreadOnly) params['unread'] = 'true';
    if (type != null) params['type'] = type;

    final response = await _dio.get('/notifications', queryParameters: params);

    return response.data['data'] as Map<String, dynamic>;
  }

  Future<void> markNotificationRead(int notificationId) async {
    await _dio.patch('/notifications/$notificationId/read');
  }

  Future<void> deleteNotification(int notificationId) async {
    await _dio.delete('/notifications/$notificationId');
  }

  // STUDENTS - GET WITH SEARCH AND PAGINATION
  Future<Map<String, dynamic>> getStudents({
    int page = 1,
    int perPage = 10,
    String? search,
  }) async {
    final response = await _dio.get(
      '/students',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );

    final data = Map<String, dynamic>.from(response.data);

    final students = (data['data'] as List)
        .map((json) => Student.fromJson(Map<String, dynamic>.from(json)))
        .toList();

    final meta = Map<String, dynamic>.from(data['meta']);

    return {
      'students': students,
      'current_page': meta['current_page'],
      'last_page': meta['last_page'],
      'per_page': meta['per_page'],
      'total': meta['total'],
    };
  }

  // CREATE STUDENT
  Future<Student> createStudent(Student student) async {
    final response = await _dio.post('/students', data: student.toJson());

    return Student.fromJson(response.data['data']);
  }

  // UPDATE STUDENT
  Future<Student> updateStudent(int id, Student student) async {
    final response = await _dio.put('/students/$id', data: student.toJson());

    return Student.fromJson(response.data['data']);
  }

  // DELETE STUDENT
  Future<void> deleteStudent(int id) async {
    await _dio.delete('/students/$id');
  }
}
