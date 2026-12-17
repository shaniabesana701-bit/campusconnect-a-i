import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../models/schedule.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  String? _error;
  ScheduleData? _schedule;
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    _loadSchedule();
  }

  Future<void> _loadSchedule() async {
    try {
      final data = await ApiService().getSchedule();

      if (!mounted) return;

      if (data.weeklySchedule.isEmpty) {
        setState(() {
          _schedule = data;
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _schedule = data;
        _isLoading = false;

        _tabController = TabController(
          length: data.weeklySchedule.length,
          vsync: this,
          initialIndex: _getTodayIndex(data.weeklySchedule),
        );
      });
    } on DioException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.response?.data["message"] ?? "Could not load schedule.";
        _isLoading = false;
      });
    }
  }

  int _getTodayIndex(List<DaySchedule> days) {
    final today = [
      "Monday",
      "Tuesday",
      "Wednesday",
      "Thursday",
      "Friday",
      "Saturday",
      "Sunday",
    ][DateTime.now().weekday - 1];

    final index = days.indexWhere((d) => d.day == today);

    return index == -1 ? 0 : index;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!),
              TextButton(onPressed: _loadSchedule, child: const Text("Retry")),
            ],
          ),
        ),
      );
    }

    if (_schedule == null) {
      return const Scaffold(body: Center(child: Text("No schedule data.")));
    }

    final days = _schedule!.weeklySchedule;
    final summary = _schedule!.summary;

    if (days.isEmpty || _tabController == null) {
      return const Scaffold(
        body: Center(child: Text("No schedule data available.")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text("Schedule — ${_schedule!.student["name"]}"),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: days.map((d) => Tab(text: d.day.substring(0, 3))).toList(),
        ),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.blue.shade50,
            child: Text(
              "${summary["total_subjects"]} subjects · "
              "${summary["total_units"]} units · "
              "${summary["school_year"]} "
              "${summary["semester"]} Sem",
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: days.map((day) => _buildDayView(day)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayView(DaySchedule day) {
    if (day.classes.isEmpty) {
      return const Center(child: Text("No classes on this day."));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: day.classes.length,
      itemBuilder: (ctx, i) {
        final c = day.classes[i];

        return Card(
          child: ListTile(
            leading: CircleAvatar(
              child: Text(
                (c["subject_code"] ?? "").toString().substring(
                  0,
                  (c["subject_code"] ?? "").toString().length >= 2
                      ? 2
                      : (c["subject_code"] ?? "").toString().length,
                ),
              ),
            ),
            title: Text(c["subject_name"] ?? c["subject_code"] ?? "Subject"),
            subtitle: Text(
              "${c["room"]} · ${c["time_start"]}-${c["time_end"]}",
            ),
            trailing: Text(c["instructor"] ?? ""),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }
}
