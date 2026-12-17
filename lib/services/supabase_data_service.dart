import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/announcement.dart';
import '../models/event.dart';
import '../models/notification.dart';
import '../models/schedule.dart';
import '../models/student.dart';

class SupabaseDataService {
  static final SupabaseDataService _instance = SupabaseDataService._internal();

  factory SupabaseDataService() => _instance;

  SupabaseDataService._internal() : _client = Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<Announcement>> getAnnouncements() async {
    final rows = await _client
        .from('announcements')
        .select()
        .order('is_pinned', ascending: false)
        .order('created_at', ascending: false);
    final now = DateTime.now().toUtc();

    return rows
        .where((row) {
          final expiresAt = row['expires_at'];
          return expiresAt == null ||
              DateTime.parse(expiresAt as String).isAfter(now);
        })
        .map((row) {
          final authorId = row['author_id'];
          return Announcement.fromJson({
            ...row,
            'user': row['author_name'] == null
                ? null
                : {
                    'id': authorId?.toString() ?? '',
                    'name': row['author_name'],
                    'role': row['author_role'],
                  },
          });
        })
        .toList();
  }

  Future<List<Event>> getEvents({String? category, String? status}) async {
    var query = _client.from('events_with_counts').select();

    if (category != null) {
      query = query.eq('category', category);
    }

    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (status == 'upcoming' || status == null) {
      query = query.gte('event_date', today);
    } else if (status == 'past') {
      query = query.lt('event_date', today);
    }

    final rows = await query
        .order('event_date', ascending: true)
        .order('time_start', ascending: true);

    return rows
        .map(
          (row) => Event.fromJson({
            ...row,
            'date': row['event_date'],
            'time_start': row['time_start'],
          }),
        )
        .toList();
  }

  Future<void> rsvpToEvent(int eventId) async {
    await _client.rpc('rsvp_to_event', params: {'p_event_id': eventId});
  }

  Future<ScheduleData> getSchedule() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Sign in to view your schedule.');
    }

    final profile = await _client
        .from('profiles')
        .select('name, student_id')
        .eq('id', user.id)
        .single();
    final rows = await _client
        .from('class_schedules')
        .select(
          'day_of_week, subject_code, subject_name, room, time_start, '
          'time_end, instructor, units, school_year, semester',
        )
        .eq('user_id', user.id)
        .order('day_of_week', ascending: true)
        .order('time_start', ascending: true);

    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final classesByDay = <String, List<Map<String, dynamic>>>{};
    for (final row in rows) {
      final day = row['day_of_week'] as String;
      classesByDay.putIfAbsent(day, () => []).add({
        'subject_code': row['subject_code'],
        'subject_name': row['subject_name'],
        'room': row['room'],
        'time_start': row['time_start'],
        'time_end': row['time_end'],
        'instructor': row['instructor'],
      });
    }

    final totalUnits = rows.fold<num>(
      0,
      (total, row) => total + (row['units'] as num),
    );

    return ScheduleData.fromJson({
      'student': {'name': profile['name'], 'student_id': profile['student_id']},
      'weekly_schedule': [
        for (final day in weekdays)
          if (classesByDay.containsKey(day))
            {'day': day, 'classes': classesByDay[day]},
      ],
      'summary': {
        'total_subjects': rows.length,
        'total_units': totalUnits,
        'school_year': rows.isEmpty ? '—' : rows.first['school_year'],
        'semester': rows.isEmpty ? '—' : rows.first['semester'],
      },
    });
  }

  Future<Map<String, dynamic>> getNotifications() async {
    final rows = await _client
        .from('notifications')
        .select()
        .order('created_at', ascending: false);
    final notifications = rows
        .map((row) => AppNotification.fromJson(row))
        .toList();

    return {
      'notifications': notifications,
      'unread_count': notifications.where((item) => !item.isRead).length,
    };
  }

  Future<void> markNotificationRead(int notificationId) async {
    await _client
        .from('notifications')
        .update({
          'is_read': true,
          'read_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', notificationId);
  }

  Future<void> deleteNotification(int notificationId) async {
    await _client.from('notifications').delete().eq('id', notificationId);
  }

  Future<Map<String, dynamic>> getStudents({
    int page = 1,
    int perPage = 10,
    String? search,
  }) async {
    final offset = (page - 1) * perPage;
    var query = _client
        .from('students')
        .select('id, name, email, course, year_level, student_number');
    final term = search?.trim();
    if (term != null && term.isNotEmpty) {
      query = query.ilike(
        'name',
        '%${term.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_')}%',
      );
    }

    final response = await query
        .order('name', ascending: true)
        .range(offset, offset + perPage - 1)
        .count(CountOption.exact);
    final students = response.data
        .map((row) => Student.fromJson(Map<String, dynamic>.from(row)))
        .toList();
    final lastPage = (response.count / perPage).ceil();

    return {
      'students': students,
      'current_page': page,
      'last_page': lastPage == 0 ? 1 : lastPage,
      'per_page': perPage,
      'total': response.count,
    };
  }

  Future<Student> createStudent(Student student) async {
    final row = await _client
        .from('students')
        .insert(student.toJson())
        .select()
        .single();
    return Student.fromJson(row);
  }

  Future<Student> updateStudent(int id, Student student) async {
    final row = await _client
        .from('students')
        .update(student.toJson())
        .eq('id', id)
        .select()
        .single();
    return Student.fromJson(row);
  }

  Future<void> deleteStudent(int id) async {
    await _client.from('students').delete().eq('id', id);
  }
}
