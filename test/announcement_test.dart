import 'package:flutter_test/flutter_test.dart';

import 'package:campusconnect_mobile/models/announcement.dart';

void main() {
  test('announcement author ids support Supabase UUIDs', () {
    final announcement = Announcement.fromJson({
      'id': 1,
      'title': 'Campus update',
      'body': 'A campus update.',
      'category': 'General',
      'is_pinned': false,
      'user': {
        'id': 'e3e1aace-96d1-4f4a-9b57-196ea8319c95',
        'name': 'Campus Admin',
      },
    });

    expect(announcement.user?.id, 'e3e1aace-96d1-4f4a-9b57-196ea8319c95');
    expect(announcement.user?.name, 'Campus Admin');
  });
}
