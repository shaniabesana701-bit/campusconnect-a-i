import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/student.dart';
import '../providers/student_provider.dart';
import '../services/auth_service.dart';
import 'student_detail_screen.dart';

class StudentsScreen extends ConsumerStatefulWidget {
  const StudentsScreen({super.key});

  @override
  ConsumerState<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends ConsumerState<StudentsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Student> _students = [];

  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isDeleting = false;
  bool _isAdmin = false;
  String? _error;
  String _currentSearch = '';

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_onScroll);
    _loadStudents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadStudents({bool refresh = false}) async {
    if (_isLoadingMore && !refresh) return;

    setState(() {
      _isLoading = refresh || _students.isEmpty;
      _isLoadingMore = false;
      _error = null;

      if (refresh) {
        _students.clear();
        _currentPage = 1;
      }
    });

    try {
      final profile = await AuthService().getMe();
      if (profile['role'] != 'admin') {
        throw StateError(
          'Student records are available to administrators only.',
        );
      }
      _isAdmin = true;

      final result = await ref
          .read(studentRepositoryProvider)
          .getStudents(page: 1, perPage: 10, search: _currentSearch);

      if (!mounted) return;

      setState(() {
        _students
          ..clear()
          ..addAll(result['students'] as List<Student>);

        _currentPage = result['current_page'] as int;
        _lastPage = result['last_page'] as int;
        _total = result['total'] as int;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _loadMoreStudents() async {
    if (_isLoading || _isLoadingMore || _currentPage >= _lastPage) {
      return;
    }

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final nextPage = _currentPage + 1;

      final result = await ref
          .read(studentRepositoryProvider)
          .getStudents(page: nextPage, perPage: 10, search: _currentSearch);

      if (!mounted) return;

      setState(() {
        _students.addAll(result['students'] as List<Student>);
        _currentPage = result['current_page'] as int;
        _lastPage = result['last_page'] as int;
        _total = result['total'] as int;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingMore = false;
        _error = e.toString();
      });
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMoreStudents();
    }
  }

  void _searchStudents(String value) {
    _currentSearch = value.trim();
    _loadStudents(refresh: true);
  }

  Future<void> _deleteStudent(Student student) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Student'),
        content: Text('Are you sure you want to delete ${student.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!mounted || confirm != true || _isDeleting) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      await ref.read(studentRepositoryProvider).deleteStudent(student.id);

      if (!mounted) return;

      setState(() {
        _students.removeWhere((item) => item.id == student.id);
        _total = _total > 0 ? _total - 1 : 0;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Student deleted successfully!')),
      );

      // Reload first page to keep pagination data updated.
      await _loadStudents(refresh: true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete student: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  Future<void> _openStudentForm() async {
    await Navigator.pushNamed(context, '/student-form');

    if (!mounted) return;

    await _loadStudents(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadStudents(refresh: true),
          ),
        ],
      ),
      floatingActionButton: _isAdmin
          ? FloatingActionButton(
              onPressed: _openStudentForm,
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search students...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _searchStudents('');
                  },
                ),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: _searchStudents,
            ),
          ),
          if (!_isLoading && _error == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Total students: $_total'),
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null && _students.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Error loading students: $_error'),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: () => _loadStudents(refresh: true),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : _students.isEmpty
                ? const Center(child: Text('No students found.'))
                : RefreshIndicator(
                    onRefresh: () => _loadStudents(refresh: true),
                    child: ListView.builder(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _students.length + (_isLoadingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _students.length) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }

                        final student = _students[index];

                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(
                              student.name.isNotEmpty
                                  ? student.name[0].toUpperCase()
                                  : '?',
                            ),
                          ),
                          title: Text(student.name),
                          subtitle: Text(
                            '${student.course} • Year ${student.yearLevel}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: _isDeleting
                                ? null
                                : () => _deleteStudent(student),
                          ),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    StudentDetailScreen(student: student),
                              ),
                            );

                            if (!mounted) return;

                            await _loadStudents(refresh: true);
                          },
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
