/// {@category UI & Entry Point}
/// Entry point and main calendar UI connecting directly to Fluree DB v4 over HTTP.
library main;

import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'event_dialog.dart';
import 'event_model.dart';
import 'fluree_service.dart';

/// Launches the [FlureeCalendarApp].
void main() {
  runApp(const FlureeCalendarApp());
}

/// Root Material application configured for the Fluree-backed calendar.
class FlureeCalendarApp extends StatelessWidget {
  /// Creates a [FlureeCalendarApp].
  const FlureeCalendarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fluree Calendar',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const CalendarPage(),
    );
  }
}

/// Interactive monthly/weekly calendar screen backed directly by [FlureeService].
class CalendarPage extends StatefulWidget {
  /// Creates a [CalendarPage].
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

/// State controller managing Fluree queries, mutations, and calendar selection.
class _CalendarPageState extends State<CalendarPage> {
  /// Direct HTTP client communicating with the local Fluree v4 ledger.
  final FlureeService _flureeService = FlureeService(
    baseUrl: 'http://localhost:8090/v1/fluree',
    ledger: 'calendar:demo',
  );

  /// Active events grouped by normalized UTC midnight [DateTime].
  final Map<DateTime, List<CalendarEvent>> _events = {};

  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshEvents();
  }

  /// Normalizes [date] to midnight UTC so map lookups never miss due to timezones.
  DateTime _normalizeDate(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  /// Fetches all active events from [_flureeService] and rebuilds the calendar map.
  Future<void> _refreshEvents() async {
    setState(() => _isLoading = true);
    try {
      final fetched = await _flureeService.fetchEvents();
      final Map<DateTime, List<CalendarEvent>> grouped = {};

      for (final event in fetched) {
        final key = _normalizeDate(event.date);
        grouped.putIfAbsent(key, () => []).add(event);
      }

      setState(() {
        _events
          ..clear()
          ..addAll(grouped);
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Returns all [CalendarEvent] items scheduled for [day].
  List<CalendarEvent> _getEventsForDay(DateTime day) =>
      _events[_normalizeDate(day)] ?? [];

  /// Opens [showEventDialog] to create a new event or update [existingEvent].
  Future<void> _openEventDialog([CalendarEvent? existingEvent]) async {
    await showEventDialog(
      context: context,
      initialDate: _selectedDay,
      existingEvent: existingEvent,
      onSave: (String title, DateTime date, String userName) async {
        final now = DateTime.now();
        final normalizedDate = _normalizeDate(date);

        if (existingEvent == null) {
          final newEvent = CalendarEvent(
            id: now.millisecondsSinceEpoch.toString(),
            title: title,
            date: normalizedDate,
            creator: userName,
            updatedAt: now,
          );
          await _flureeService.createEvent(newEvent);
        } else {
          final updatedEvent = CalendarEvent(
            id: existingEvent.id,
            title: title,
            date: normalizedDate,
            creator: existingEvent.creator,
            lastModifiedBy: userName,
            updatedAt: now,
          );
          await _flureeService.updateEvent(updatedEvent);
        }

        setState(() {
          _selectedDay = normalizedDate;
          _focusedDay = normalizedDate;
        });
        await _refreshEvents();
      },
    );
  }

  /// Archives or deletes [event] in Fluree and refreshes the UI.
  Future<void> _removeEvent(CalendarEvent event, {required bool archive}) async {
    if (archive) {
      await _flureeService.archiveEvent(event.id);
    } else {
      await _flureeService.deleteEvent(event.id);
    }
    await _refreshEvents();
  }

  @override
  Widget build(BuildContext context) {
    final selectedEvents = _getEventsForDay(_selectedDay);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fluree Calendar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Sync with Fluree',
            onPressed: _refreshEvents,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEventDialog(),
        icon: const Icon(Icons.add),
        label: const Text('New Event'),
      ),
      body: Column(
        children: [
          TableCalendar<CalendarEvent>(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            eventLoader: _getEventsForDay,
            calendarFormat: _calendarFormat,
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            onFormatChanged: (format) {
              setState(() => _calendarFormat = format);
            },
            onPageChanged: (focusedDay) => _focusedDay = focusedDay,
          ),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : selectedEvents.isEmpty
                    ? const Center(child: Text('No events on the ledger for this day.'))
                    : ListView.builder(
                        itemCount: selectedEvents.length,
                        itemBuilder: (context, index) {
                          final event = selectedEvents[index];
                          final audit = event.lastModifiedBy != null
                              ? 'Created by ${event.creator} • Edited by ${event.lastModifiedBy}'
                              : 'Created by ${event.creator}';

                          return ListTile(
                            title: Text(event.title),
                            subtitle: Text('$audit\nID: ${event.id}'),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.indigo),
                                  tooltip: 'Edit / Move',
                                  onPressed: () => _openEventDialog(event),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.archive, color: Colors.orange),
                                  tooltip: 'Archive Event',
                                  onPressed: () => _removeEvent(event, archive: true),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  tooltip: 'Delete Event',
                                  onPressed: () => _removeEvent(event, archive: false),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

