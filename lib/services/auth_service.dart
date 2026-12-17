import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();

  factory AuthService() => _instance;

  AuthService._internal() : _client = Supabase.instance.client;

  final SupabaseClient _client;

  bool get hasSession => _client.auth.currentSession != null;

  Future<Map<String, dynamic>> login(String email, String password) async {
    await _client.auth.signInWithPassword(email: email, password: password);
    return getMe();
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String? studentId,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'name': name,
        if (studentId != null && studentId.isNotEmpty) 'student_id': studentId,
      },
    );

    return response.session != null;
  }

  Future<Map<String, dynamic>> getMe() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw StateError('There is no active Supabase session.');
    }

    final profile = await _client
        .from('profiles')
        .select('id, email, name, student_id, role')
        .eq('id', user.id)
        .single();

    return {...profile, 'email': user.email ?? profile['email']};
  }

  Future<void> logout() async {
    await _client.auth.signOut();
  }

  Future<Map<String, dynamic>> updateProfile({
    String? name,
    String? studentId,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw StateError('There is no active Supabase session.');
    }

    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (studentId != null) updates['student_id'] = studentId;

    if (updates.isNotEmpty) {
      await _client.from('profiles').update(updates).eq('id', user.id);
    }

    return getMe();
  }
}
