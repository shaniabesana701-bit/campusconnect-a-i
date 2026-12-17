import 'package:flutter/material.dart';

import '../services/supabase_data_service.dart';

class ScheduleFormScreen extends StatefulWidget {
  const ScheduleFormScreen({super.key});

  @override
  State<ScheduleFormScreen> createState() => _ScheduleFormScreenState();
}

class _ScheduleFormScreenState extends State<ScheduleFormScreen> {
  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _semesters = ['First', 'Second', 'Summer'];

  final _formKey = GlobalKey<FormState>();
  final _subjectCodeController = TextEditingController();
  final _subjectNameController = TextEditingController();
  final _roomController = TextEditingController();
  final _instructorController = TextEditingController();
  final _unitsController = TextEditingController(text: '3');
  final _schoolYearController = TextEditingController();
  String _day = 'Monday';
  String _semester = 'First';
  TimeOfDay? _timeStart;
  TimeOfDay? _timeEnd;
  bool _isSaving = false;

  Future<void> _pickTime({required bool start}) async {
    final time = await showTimePicker(
      context: context,
      initialTime: start
          ? (_timeStart ?? const TimeOfDay(hour: 8, minute: 0))
          : (_timeEnd ?? const TimeOfDay(hour: 9, minute: 0)),
    );
    if (!mounted || time == null) return;
    setState(() {
      if (start) {
        _timeStart = time;
      } else {
        _timeEnd = time;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final start = _timeStart!;
    final end = _timeEnd!;
    if (end.hour * 60 + end.minute <= start.hour * 60 + start.minute) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after start time.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await SupabaseDataService().createSharedSchedule(
        dayOfWeek: _day,
        subjectCode: _subjectCodeController.text.trim(),
        subjectName: _subjectNameController.text.trim(),
        room: _roomController.text.trim(),
        timeStart: _formatTime(start),
        timeEnd: _formatTime(end),
        instructor: _instructorController.text.trim(),
        units: double.parse(_unitsController.text.trim()),
        schoolYear: _schoolYearController.text.trim(),
        semester: _semester,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create schedule: $error')),
      );
    }
  }

  String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}:00';

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;

  @override
  void dispose() {
    _subjectCodeController.dispose();
    _subjectNameController.dispose();
    _roomController.dispose();
    _instructorController.dispose();
    _unitsController.dispose();
    _schoolYearController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add class to shared schedule')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _day,
              decoration: const InputDecoration(labelText: 'Day'),
              items: _days
                  .map((day) => DropdownMenuItem(value: day, child: Text(day)))
                  .toList(),
              onChanged: _isSaving
                  ? null
                  : (value) => setState(() => _day = value!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _subjectCodeController,
              decoration: const InputDecoration(labelText: 'Subject code'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _subjectNameController,
              decoration: const InputDecoration(labelText: 'Subject name'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _roomController,
              decoration: const InputDecoration(labelText: 'Room'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _timePicker(start: true)),
                const SizedBox(width: 12),
                Expanded(child: _timePicker(start: false)),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _instructorController,
              decoration: const InputDecoration(labelText: 'Instructor'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _unitsController,
              decoration: const InputDecoration(labelText: 'Units'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                final units = double.tryParse(value?.trim() ?? '');
                return units == null || units <= 0
                    ? 'Enter a number greater than 0.'
                    : null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _schoolYearController,
              decoration: const InputDecoration(
                labelText: 'School year',
                hintText: '2026-2027',
              ),
              validator: _required,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _semester,
              decoration: const InputDecoration(labelText: 'Semester'),
              items: _semesters
                  .map(
                    (semester) => DropdownMenuItem(
                      value: semester,
                      child: Text(semester),
                    ),
                  )
                  .toList(),
              onChanged: _isSaving
                  ? null
                  : (value) => setState(() => _semester = value!),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Add to shared schedule'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timePicker({required bool start}) {
    final time = start ? _timeStart : _timeEnd;
    return FormField<TimeOfDay>(
      validator: (_) =>
          time == null ? 'Choose ${start ? 'start' : 'end'} time.' : null,
      builder: (field) => InputDecorator(
        decoration: InputDecoration(
          labelText: start ? 'Start time' : 'End time',
          errorText: field.errorText,
        ),
        child: TextButton(
          onPressed: _isSaving ? null : () => _pickTime(start: start),
          child: Text(time?.format(context) ?? 'Choose'),
        ),
      ),
    );
  }
}
