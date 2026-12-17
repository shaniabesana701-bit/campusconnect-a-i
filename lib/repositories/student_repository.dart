import '../models/student.dart';
import '../services/api_service.dart';

class StudentRepository {
  final ApiService _apiService = ApiService();

  // GET STUDENTS WITH SEARCH AND PAGINATION
  Future<Map<String, dynamic>> getStudents({
    int page = 1,
    int perPage = 10,
    String? search,
  }) {
    return _apiService.getStudents(
      page: page,
      perPage: perPage,
      search: search,
    );
  }

  // CREATE STUDENT
  Future<Student> createStudent(Student student) {
    return _apiService.createStudent(student);
  }

  // UPDATE STUDENT
  Future<Student> updateStudent(int id, Student student) {
    return _apiService.updateStudent(id, student);
  }

  // DELETE STUDENT
  Future<void> deleteStudent(int id) {
    return _apiService.deleteStudent(id);
  }
}
