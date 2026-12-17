import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/student_repository.dart';

final studentRepositoryProvider = Provider<StudentRepository>((ref) {
  return StudentRepository();
});

// STUDENT SEARCH
final studentSearchProvider = StateProvider<String>((ref) {
  return '';
});

// STUDENT LIST WITH PAGINATION
final studentListProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repository = ref.watch(studentRepositoryProvider);
  final search = ref.watch(studentSearchProvider);

  return repository.getStudents(page: 1, perPage: 10, search: search);
});
