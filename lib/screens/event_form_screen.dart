import 'package:flutter/material.dart';

import '../services/supabase_data_service.dart';

class EventFormScreen extends StatefulWidget {
  const EventFormScreen({super.key});

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _categoryController = TextEditingController(text: 'General');
  final _capacityController = TextEditingController(text: '100');
  DateTime? _eventDate;
  TimeOfDay? _startTime;
  bool _isFree = true;
  bool _isSaving = false;

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _eventDate ?? today,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(today.year + 5),
    );
    if (!mounted || date == null) return;
    setState(() => _eventDate = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
    );
    if (!mounted || time == null) return;
    setState(() => _startTime = time);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final date = _eventDate!;
    final time = _startTime!;
    final capacity = int.parse(_capacityController.text.trim());

    setState(() => _isSaving = true);
    try {
      await SupabaseDataService().createEvent(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        location: _locationController.text.trim(),
        eventDate:
            '${date.year.toString().padLeft(4, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}',
        timeStart:
            '${time.hour.toString().padLeft(2, '0')}:'
            '${time.minute.toString().padLeft(2, '0')}:00',
        category: _categoryController.text.trim(),
        capacity: capacity,
        isFree: _isFree,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not create event: $error')));
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _categoryController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create event')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Event title'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
              minLines: 2,
              maxLines: 5,
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(labelText: 'Location'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _categoryController,
              decoration: const InputDecoration(labelText: 'Category'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            FormField<DateTime>(
              validator: (_) => _eventDate == null ? 'Choose a date.' : null,
              builder: (field) => InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Event date',
                  errorText: field.errorText,
                ),
                child: TextButton.icon(
                  onPressed: _isSaving ? null : _pickDate,
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    _eventDate == null
                        ? 'Choose date'
                        : MaterialLocalizations.of(
                            context,
                          ).formatMediumDate(_eventDate!),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FormField<TimeOfDay>(
              validator: (_) =>
                  _startTime == null ? 'Choose a start time.' : null,
              builder: (field) => InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Start time',
                  errorText: field.errorText,
                ),
                child: TextButton.icon(
                  onPressed: _isSaving ? null : _pickTime,
                  icon: const Icon(Icons.access_time),
                  label: Text(_startTime?.format(context) ?? 'Choose time'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _capacityController,
              decoration: const InputDecoration(labelText: 'Capacity'),
              keyboardType: TextInputType.number,
              validator: (value) {
                final capacity = int.tryParse(value?.trim() ?? '');
                return capacity == null || capacity < 1
                    ? 'Enter a capacity of at least 1.'
                    : null;
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Free event'),
              value: _isFree,
              onChanged: _isSaving
                  ? null
                  : (value) => setState(() => _isFree = value),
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
                  : const Text('Publish event'),
            ),
          ],
        ),
      ),
    );
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;
}
