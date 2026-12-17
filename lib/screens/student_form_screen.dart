import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/student.dart';
import '../providers/student_provider.dart';
import 'package:dio/dio.dart';

class StudentFormScreen extends ConsumerStatefulWidget {
  final Student? student;

  const StudentFormScreen({super.key, this.student});

  @override
  ConsumerState<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends ConsumerState<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _courseController;
  late final TextEditingController _yearController;
  late final TextEditingController _studentNumberController;

  bool _isSaving = false;
  String? _serverError;

  @override
  void initState() {
    super.initState();

    final student = widget.student;

    _nameController = TextEditingController(text: student?.name ?? '');
    _emailController = TextEditingController(text: student?.email ?? '');
    _courseController = TextEditingController(text: student?.course ?? '');
    _yearController = TextEditingController(
      text: student?.yearLevel.toString() ?? '',
    );
    _studentNumberController = TextEditingController(
      text: student?.studentNumber ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _courseController.dispose();
    _yearController.dispose();
    _studentNumberController.dispose();
    super.dispose();
  }

  Future<void> _saveStudent() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _serverError = null;
    });

    final student = Student(
      id: widget.student?.id ?? 0,
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      course: _courseController.text.trim(),
      yearLevel: int.parse(_yearController.text.trim()),
      studentNumber: _studentNumberController.text.trim(),
    );

    try {
      if (widget.student == null) {
        await ref.read(studentRepositoryProvider).createStudent(student);
      } else {
        await ref
            .read(studentRepositoryProvider)
            .updateStudent(widget.student!.id, student);
      }

      ref.invalidate(studentListProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.student == null
                  ? 'Student created successfully!'
                  : 'Student updated successfully!',
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      String errorMessage = 'Something went wrong. Please try again.';

      if (e is DioException) {
        final responseData = e.response?.data;

        if (responseData is Map) {
          if (responseData['errors'] is Map) {
            final errors = responseData['errors'] as Map;

            errorMessage = errors.values
                .expand((messages) => messages is List ? messages : [messages])
                .join('\n');
          } else if (responseData['message'] != null) {
            errorMessage = responseData['message'].toString();
          }
        }
      }

      if (mounted) {
        setState(() {
          _serverError = errorMessage;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.student != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Student' : 'Add Student')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              if (_serverError != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  color: Colors.red.shade100,
                  child: Text(
                    _serverError!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),

              _buildField(
                label: 'Full Name',
                controller: _nameController,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Name is required'
                    : null,
              ),

              _buildField(
                label: 'Email',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Email is required';
                  }
                  if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(value.trim())) {
                    return 'Enter a valid email';
                  }
                  return null;
                },
              ),

              _buildField(
                label: 'Course',
                controller: _courseController,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Course is required'
                    : null,
              ),

              _buildField(
                label: 'Year Level',
                controller: _yearController,
                keyboardType: TextInputType.number,
                validator: (value) {
                  final year = int.tryParse(value ?? '');
                  if (year == null || year < 1 || year > 5) {
                    return 'Enter a valid year level (1–5)';
                  }
                  return null;
                },
              ),

              _buildField(
                label: 'Student Number',
                controller: _studentNumberController,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Student number is required'
                    : null,
              ),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveStudent,
                  child: _isSaving
                      ? const CircularProgressIndicator()
                      : Text(isEditing ? 'Update Student' : 'Create Student'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
