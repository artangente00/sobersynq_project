import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/event_model.dart';
import '../screens/event_detail_screen.dart';
import '../services/event_service.dart';

class EventCalendarScreen extends StatefulWidget {
  final String userId;
  final String userName;

  const EventCalendarScreen({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<EventCalendarScreen> createState() => _EventCalendarScreenState();
}

class _EventCalendarScreenState extends State<EventCalendarScreen> {
  final _eventSvc = EventService();
  late DateTime _month;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month, 1);
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  bool _sameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime _atMidnight(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF4B60D4),
              Color(0xFF7B3F80),
              Color(0xFF0D0E15),
              Color(0xFF06070B),
            ],
            stops: [0, 0.2, 0.45, 0.68],
          ),
        ),
        child: SafeArea(
          child: StreamBuilder<List<EventModel>>(
            stream: _eventSvc.getEvents(),
            builder: (context, snap) {
              final all = snap.data ?? const <EventModel>[];
              final monthEvents = all
                  .where((e) =>
                      e.date.year == _month.year && e.date.month == _month.month)
                  .toList();
              final selectedEvents = all
                  .where((e) => _sameDate(e.date, _selectedDay))
                  .toList()
                ..sort((a, b) => a.date.compareTo(b.date));

              return Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 330),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              DateFormat('MMMM').format(_month),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 24,
                              ),
                            ),
                            const Spacer(),
                            _circleBtn(Icons.search),
                            const SizedBox(width: 10),
                            _circleBtn(Icons.tune),
                            const SizedBox(width: 10),
                            _todayBtn(),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _weekdayHeader(),
                        const SizedBox(height: 8),
                        Expanded(child: _calendarGrid(monthEvents)),
                      ],
                    ),
                  ),
                  _bottomPanel(selectedEvents),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _circleBtn(IconData icon) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Icon(icon, color: Colors.white, size: 30),
    );
  }

  Widget _todayBtn() {
    final now = DateTime.now();
    return GestureDetector(
      onTap: () {
        setState(() {
          _month = DateTime(now.year, now.month, 1);
          _selectedDay = DateTime(now.year, now.month, now.day);
        });
      },
      child: Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        ),
        child: const Center(
          child: Text(
            'Today',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
        ),
      ),
    );
  }

  Widget _weekdayHeader() {
    const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return Row(
      children: days
          .map(
            (d) => Expanded(
              child: Center(
                child: Text(
                  d,
                  style:
                      TextStyle(color: Colors.white.withValues(alpha: 0.62), fontSize: 17),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _calendarGrid(List<EventModel> monthEvents) {
    final firstWeekday = _month.weekday % 7;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final cells = List<DateTime?>.filled(42, null);
    for (var d = 1; d <= daysInMonth; d++) {
      cells[firstWeekday + d - 1] = DateTime(_month.year, _month.month, d);
    }

    EventModel? eventForDay(DateTime day) {
      for (final e in monthEvents) {
        if (_sameDate(e.date, day)) return e;
      }
      return null;
    }

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 42,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemBuilder: (_, i) {
        final day = cells[i];
        if (day == null) return const SizedBox.shrink();
        final selected = _sameDate(_selectedDay, day);
        final event = eventForDay(day);

        return GestureDetector(
          onTap: () => setState(() => _selectedDay = _atMidnight(day)),
          child: Stack(
            children: [
              Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: selected
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF8EC8FF),
                          border: Border.all(
                            color: Colors.black.withValues(alpha: 0.55),
                            width: 1.6,
                          ),
                        )
                      : null,
                  child: Center(
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        color: selected
                            ? Colors.black.withValues(alpha: 0.85)
                            : Colors.white.withValues(alpha: 0.84),
                        fontSize: 18,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
              if (event != null)
                Positioned(
                  right: 0,
                  top: 0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.9),
                          width: 1.5,
                        ),
                        image: DecorationImage(
                          fit: BoxFit.cover,
                          image: event.coverImageUrl != null &&
                                  event.coverImageUrl!.isNotEmpty
                              ? NetworkImage(event.coverImageUrl!)
                              : const AssetImage('assets/images/soberevents.png')
                                  as ImageProvider,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _bottomPanel(List<EventModel> selectedEvents) {
    final now = DateTime.now();
    final isToday = _sameDate(now, _selectedDay);
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        height: 330,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.86),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          children: [
            Container(
              width: 70,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '${isToday ? 'Today - ' : ''}${DateFormat('EEEE - MMM d').format(_selectedDay)}',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 18),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: selectedEvents.isNotEmpty
                  ? Align(
                      alignment: Alignment.topCenter,
                      child: _eventTile(
                        selectedEvents.first,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EventDetailScreen(
                              event: selectedEvents.first,
                              userId: widget.userId,
                              userName: widget.userName,
                            ),
                          ),
                        ),
                      ),
                    )
                  : _emptyState(),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: _calendarModeToggle(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _eventTile(EventModel event, {required VoidCallback onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 92,
                  height: 92,
                  child: event.coverImageUrl != null && event.coverImageUrl!.isNotEmpty
                      ? Image.network(event.coverImageUrl!, fit: BoxFit.cover)
                      : Image.asset('assets/images/soberevents.png', fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        DateFormat('EEE - h:mma').format(event.date).toLowerCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      event.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'You - Hosting',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.76), fontSize: 17),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('?', style: TextStyle(fontSize: 36, color: Colors.white)),
          const SizedBox(height: 10),
          const Text(
            'Commitment issues?',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20),
          ),
          const SizedBox(height: 5),
          Text(
            'Just say I do...want to host',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 17),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'Commit to a party',
              style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 17),
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendarModeToggle() {
    return Container(
      width: 150,
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: const [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.all(Radius.circular(999)),
              ),
              child: Center(
                child: Icon(Icons.calendar_today, color: Colors.black),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Icon(Icons.list_alt, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
