/// Entry point and primary calendar screen UI for the file-persisted calendar app.
///
/// Connects to the local Clojure socket server via [CalendarSocketClient],
/// loads persisted [CalendarEvent] items through [EventFileStorage], and
/// renders an interactive monthly calendar with create, edit, archive, and
/// delete workflows.
library main;

import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'event_dialog.dart';
import 'event_model.dart';
import 'event_storage.dart';

/// Initializes the [CalendarSocketClient] and launches the calendar application.
void main() {
  final socketClient =
      CalendarSocketClient('localhost', 12345); // Connect to Clojure socket server
  runApp(
    MaterialApp(
      home: PersistedEventCalendarPage(socketClient: socketClient),
    ),
  );
}

/// Top-level page widget displaying the interactive calendar and daily event list.
class PersistedEventCalendarPage extends StatefulWidget {
  /// TCP socket client used to sync calendar events with the backend server.
  final CalendarSocketClient socketClient;

  /// Creates a [PersistedEventCalendarPage] backed by [socketClient].
  const PersistedEventCalendarPage({super.key, required this.socketClient});

  @override
  State<PersistedEventCalendarPage> createState() =>
      _PersistedEventCalendarPageState();
}

/// State controller managing loaded [CalendarEvent] items and user interactions.
class _PersistedEventCalendarPageState
    extends State<PersistedEventCalendarPage> {
  /// Storage service handling local JSON persistence and socket synchronization.
  late final EventFileStorage _storage;

  /// Events indexed by their normalized UTC midnight [DateTime].
  final Map<DateTime, List<CalendarEvent>> _events = {};

  /// Currently visible month/page focus date in [TableCalendar].
  DateTime _focusedDay = DateTime.now();

  /// Currently highlighted day whose events are listed below the calendar.
  DateTime _selectedDay = DateTime.now();

  /// Whether initial event files are still loading from disk.
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _storage = EventFileStorage(widget.socketClient);
    _loadEventsFromDisk();
  }

  /// Strips time components from [date], returning midnight in UTC.
  ///
  /// Ensures consistent map lookups regardless of local timezones or hours.
  DateTime _normalizeDate(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  /// Loads all active events from [_storage] and groups them by normalized date.
  Future<void> _loadEventsFromDisk() async {
    final loadedEvents = await _storage.loadAllEvents();
    final Map<DateTime, List<CalendarEvent>> grouped = {};

    for (final event in loadedEvents) {
      final key = _normalizeDate(event.date);
      grouped.putIfAbsent(key, () => []).add(event);
    }

    setState(() {
      _events.clear();
      _events.addAll(grouped);
      _isLoading = false;
    });
  }

  /// Returns all [CalendarEvent] items scheduled on [day].
  List<CalendarEvent> _getEventsForDay(DateTime day) =>
      _events[_normalizeDate(day)] ?? [];

  /// Creates a new [CalendarEvent] or updates [existingEvent], then persists it.
  ///
  /// When [existingEvent] is provided, removes it from its previous date bucket
  /// before saving the updated record with [userName] as `lastModifiedBy`.
  Future<void> _handleSave({
    CalendarEvent? existingEvent,
    required String title,
    required DateTime date,
    required String userName,
  }) async {
    final normalizedNewDate = _normalizeDate(date);
    final now = DateTime.now();
    late CalendarEvent eventToSave;

    if (existingEvent == null) {
      eventToSave = CalendarEvent(
        id: now.millisecondsSinceEpoch.toString(),
        title: title,
        date: normalizedNewDate,
        creator: userName,
        updatedAt: now,
      );
    } else {
      final normalizedOldDate = _normalizeDate(existingEvent.date);
      _events[normalizedOldDate]?.remove(existingEvent);
      if (_events[normalizedOldDate]?.isEmpty ?? false) {
        _events.remove(normalizedOldDate);
      }

      eventToSave = CalendarEvent(
        id: existingEvent.id,
        title: title,
        date: normalizedNewDate,
        creator: existingEvent.creator,
        lastModifiedBy: userName,
        updatedAt: now,
      );
    }

    await _storage.saveEventFile(eventToSave);

    setState(() {
      _events.putIfAbsent(normalizedNewDate, () => []).add(eventToSave);
      _selectedDay = normalizedNewDate;
      _focusedDay = normalizedNewDate;
    });
  }

  /// Archives or permanently deletes [event] from disk and removes it from UI state.
  ///
  /// Set [archive] to `true` to move the file to the archive folder, or `false`
  /// to delete it permanently.
  Future<void> _removeEvent(
    CalendarEvent event, {
    required bool archive,
  }) async {
    if (archive) {
      await _storage.archiveEventFile(event);
    } else {
      await _storage.deleteEventFilePermanently(event);
    }

    setState(() {
      final normalizedDate = _normalizeDate(event.date);
      _events[normalizedDate]?.remove(event);
      if (_events[normalizedDate]?.isEmpty ?? false) {
        _events.remove(normalizedDate);
      }
    });
  }

  /// Opens the modal form dialog to create a new event or edit [event].
  void _openDialog([CalendarEvent? event]) {
    showEventDialog(
      context: context,
      initialDate: _selectedDay,
      existingEvent: event,
      onSave: (title, date, userName) => _handleSave(
        existingEvent: event,
        title: title,
        date: date,
        userName: userName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedEvents = _getEventsForDay(_selectedDay);

    return Scaffold(
      appBar: AppBar(title: const Text('File-Persisted Calendar')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openDialog(),
        child: const Icon(Icons.add),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                TableCalendar<CalendarEvent>(
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2030, 12, 31),
                  focusedDay: _focusedDay,
                  selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                  eventLoader: _getEventsForDay,
                  onDaySelected: (selectedDay, focusedDay) {
                    setState(() {
                      _selectedDay = selectedDay;
                      _focusedDay = focusedDay;
                    });
                  },
                  onPageChanged: (focusedDay) => _focusedDay = focusedDay,
                ),
                const Divider(),
                Expanded(
                  child: selectedEvents.isEmpty
                      ? const Center(child: Text('No events for this day.'))
                      : ListView.builder(
                          itemCount: selectedEvents.length,
                          itemBuilder: (context, index) {
                            final event = selectedEvents[index];
                            final auditText = event.lastModifiedBy != null
                                ? 'Created by ${event.creator} • Edited by ${event.lastModifiedBy}'
                                : 'Created by ${event.creator}';

                            return ListTile(
                              title: Text(event.title),
                              subtitle:
                                  Text('$auditText\nFile: ${event.id}.json'),
                              isThreeLine: true,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit,
                                        color: Colors.blue),
                                    tooltip: 'Edit / Move',
                                    onPressed: () => _openDialog(event),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.archive,
                                        color: Colors.orange),
                                    tooltip: 'Move to Archive',
                                    onPressed: () =>
                                        _removeEvent(event, archive: true),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.red),
                                    tooltip: 'Delete Permanently',
                                    onPressed: () =>
                                        _removeEvent(event, archive: false),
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
Use code with caution.

Why You Might Still Add Brief /// Comments to the Other 3 Files

Even though main.dart orchestrates everything, adding brief /// comments to the public classes and methods in event_model.dart, event_storage.dart, and event_dialog.dart unlocks two big benefits:
1. Clickable [Bracket] Links Work: In the main.dart code above, [CalendarEvent], [EventFileStorage], and [showEventDialog] become live clickable links in dart doc (and rich tooltips in your editor) because they point to definitions in those other 3 files.
2. dcdg_dart3 + dart doc Synergy: dcdg_dart3 will automatically scan all 4 files in lib/ to draw the relationships between PersistedEventCalendarPage, EventFileStorage, CalendarSocketClient, and CalendarEvent in one unified diagram.
If you'd like to share event_model.dart, event_storage.dart, or event_dialog.dart, I can add matching /// doc comments to them so all your [Bracket] cross-references resolve cleanly across the entire project.


