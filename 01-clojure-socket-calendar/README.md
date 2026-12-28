# Flutter Event Calendar

A lightweight calendar application for creating, editing, archiving, and persisting scheduled events locally.

## Features
* Interactive monthly and weekly calendar views.
* Local event persistence with creator and editor tracking.
* Archive and permanent deletion workflows.

## Architecture Overview
The codebase is organized into four core modules under `lib/`:

* **`main.dart`**: App entry point and primary calendar screen UI.
* **`event_model.dart`**: Data structures and JSON serialization for calendar events.
* **`event_storage.dart`**: File-system persistence, archiving, and event queries.
* **`event_dialog.dart`**: Modal form dialog for creating and updating events.

```mermaid
classDiagram
class PersistedEventCalendarPage
PersistedEventCalendarPage : +socketClient InvalidType
PersistedEventCalendarPage o-- InvalidType
PersistedEventCalendarPage : +createState() State<InvalidType>

class _PersistedEventCalendarPageState
_PersistedEventCalendarPageState : -_storage InvalidType
_PersistedEventCalendarPageState o-- InvalidType
_PersistedEventCalendarPageState : -_events Map~DateTime, List~InvalidType~~
_PersistedEventCalendarPageState : -_focusedDay DateTime
_PersistedEventCalendarPageState : -_selectedDay DateTime
_PersistedEventCalendarPageState : -_isLoading bool
_PersistedEventCalendarPageState : +initState() void
_PersistedEventCalendarPageState : -_normalizeDate() DateTime
_PersistedEventCalendarPageState : -_loadEventsFromDisk() Future<void>
_PersistedEventCalendarPageState : -_getEventsForDay() List<InvalidType>
_PersistedEventCalendarPageState : -_handleSave() Future<void>
_PersistedEventCalendarPageState : -_removeEvent() Future<void>
_PersistedEventCalendarPageState : -_openDialog() void
_PersistedEventCalendarPageState : +build() Widget

class CalendarSocketClient
CalendarSocketClient : +host String
CalendarSocketClient : +port int
CalendarSocketClient : +sendMessage() Future<void>

class EventFileStorage
EventFileStorage : +socketClient CalendarSocketClient
EventFileStorage o-- CalendarSocketClient
EventFileStorage : -_eventsDir Future~Directory~
EventFileStorage : -_archiveDir Future~Directory~
EventFileStorage : +loadAllEvents() Future<List<CalendarEvent>>
EventFileStorage : +saveEventFile() Future<void>
EventFileStorage : +archiveEventFile() Future<void>
EventFileStorage : +deleteEventFilePermanently() Future<void>

class CalendarEvent
CalendarEvent : +id String
CalendarEvent : +title String
CalendarEvent : +date DateTime
CalendarEvent : +creator String
CalendarEvent : +lastModifiedBy String?
CalendarEvent : +updatedAt DateTime
CalendarEvent : +toJson() Map<String, dynamic>```

## Getting Started
1. Install dependencies:
   ```bash
   flutter pub get
   ```
2. Run the app:
   ```bash
   flutter run
   ```

## Generating Documentation
* **API Docs**: Run `dart doc` to generate HTML documentation in `doc/api/`.
* **Class Diagram**: Run `dcdg_dart3 -b mermaid --exclude '^flutter'` to refresh the architecture diagram.


- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
