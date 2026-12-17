class Student {
  final int id;
  final String name;
  final String email;
  final String course;
  final int yearLevel;
  final String studentNumber;

  Student({
    required this.id,
    required this.name,
    required this.email,
    required this.course,
    required this.yearLevel,
    required this.studentNumber,
  });

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      course: json['course'],
      yearLevel: json['year_level'],
      studentNumber: json['student_number'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'course': course,
      'year_level': yearLevel,
      'student_number': studentNumber,
    };
  }
}
