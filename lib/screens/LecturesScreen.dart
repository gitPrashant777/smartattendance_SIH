import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_scope.dart';
import '../models/lecture_model.dart';

class LecturesScreen extends StatefulWidget {
  const LecturesScreen({super.key});

  @override
  State<LecturesScreen> createState() => _LecturesScreenState();
}

class _LecturesScreenState extends State<LecturesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppScope.read(context).loadLectures();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<Lecture> _today(List<Lecture> lectures) {
    final now = DateTime.now();
    return lectures.where((lecture) =>
        lecture.date.year == now.year &&
        lecture.date.month == now.month &&
        lecture.date.day == now.day).toList();
  }

  List<Lecture> _upcoming(List<Lecture> lectures) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return lectures.where((lecture) {
      final lectureDay = DateTime(lecture.date.year, lecture.date.month, lecture.date.day);
      return lectureDay.isAfter(today);
    }).toList();
  }

  List<Lecture> _past(List<Lecture> lectures) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return lectures.where((lecture) {
      final lectureDay = DateTime(lecture.date.year, lecture.date.month, lecture.date.day);
      return lectureDay.isBefore(today);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final vm = AppScope.watch(context);
    final lectures = vm.lectures;
    final today = _today(lectures);
    final upcoming = _upcoming(lectures);
    final past = _past(lectures);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('My Lectures', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('Academic Schedule', style: TextStyle(fontSize: 12, color: Colors.white60)),
          ],
        ),
        actions: [
          IconButton(
            onPressed: vm.loadLectures,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF3B82F6),
          labelColor: const Color(0xFF3B82F6),
          unselectedLabelColor: Colors.white60,
          tabs: [
            Tab(text: 'All (${lectures.length})'),
            Tab(text: 'Today (${today.length})'),
            Tab(text: 'Upcoming (${upcoming.length})'),
            Tab(text: 'Past (${past.length})'),
          ],
        ),
      ),
      body: vm.lecturesLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF3B82F6)),
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _LectureList(lectures: lectures),
                _LectureList(lectures: today, emptyText: 'No lectures scheduled for today'),
                _LectureList(lectures: upcoming, emptyText: 'No upcoming lectures scheduled'),
                _LectureList(lectures: past, emptyText: 'No past lectures found'),
              ],
            ),
    );
  }
}

class _LectureList extends StatelessWidget {
  final List<Lecture> lectures;
  final String emptyText;

  const _LectureList({
    required this.lectures,
    this.emptyText = 'No lectures found',
  });

  @override
  Widget build(BuildContext context) {
    if (lectures.isEmpty) {
      return Center(
        child: Text(
          emptyText,
          style: const TextStyle(color: Colors.white70),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: AppScope.read(context).loadLectures,
      color: const Color(0xFF3B82F6),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: lectures.length,
        itemBuilder: (context, index) {
          final lecture = lectures[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        lecture.lectureName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _StatusBadge(status: lecture.status, active: lecture.qrSessionActive),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  lecture.subject,
                  style: const TextStyle(color: Color(0xFF60A5FA)),
                ),
                const SizedBox(height: 12),
                Text(
                  '${lecture.teacherName} - ${lecture.lectureClass}-${lecture.section}',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 6),
                Text(
                  '${DateFormat('MMM dd, yyyy').format(lecture.date)} - ${lecture.startTime} to ${lecture.endTime}',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  final bool active;

  const _StatusBadge({
    required this.status,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    Color color;
    String text;

    if (active) {
      color = const Color(0xFF10B981);
      text = 'LIVE';
    } else {
      switch (status.toLowerCase()) {
        case 'completed':
          color = const Color(0xFF6B7280);
          text = 'COMPLETED';
          break;
        case 'cancelled':
          color = const Color(0xFFEF4444);
          text = 'CANCELLED';
          break;
        case 'active':
          color = const Color(0xFF3B82F6);
          text = 'ACTIVE';
          break;
        default:
          color = const Color(0xFF8B5CF6);
          text = 'SCHEDULED';
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
