import '../models/student.dart';
import '../services/supabase_data_service.dart';

class StudentRepository {
  final SupabaseDataService _dataService = SupabaseDataService();

  // GET STUDENTS WITH SEARCH AND PAGINATION
  Future<Map<String, dynamic>> getStudents({
    int page = 1,
    int perPage = 10,
    String? search,
  }) {
    return _dataService.getStudents(
      page: page,
      perPage: perPage,
      search: search,
    );
  }

  // CREATE STUDENT
  Future<Student> createStudent(Student student) {
    return _dataService.createStudent(student);
  }

  // UPDATE STUDENT
  Future<Student> updateStudent(int id, Student student) {
    return _dataService.updateStudent(id, student);
  }

  // DELETE STUDENT
  Future<void> deleteStudent(int id) {
    return _dataService.deleteStudent(id);
  }
}
