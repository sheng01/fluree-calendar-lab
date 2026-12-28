# Fluree Flutter Event Calendar

A lightweight calendar application for creating, editing, archiving, and persisting scheduled events to fluree ledger.

## Features
* Interactive monthly and weekly calendar views.
* Local event persistence with creator and editor tracking.
* Archive and permanent deletion workflows.

## Architecture Overview
The codebase is organized into four core modules under `lib/`:

* **`main.dart`**: App entry point and primary calendar screen UI.
* **`event_model.dart`**: Data structures and JSON serialization for calendar events.
* **`fluree_service.dart`**: File-system persistence, archiving, and event queries.
* **`event_dialog.dart`**: Modal form dialog for creating and updating events.

```mermaid
  GNU nano 8.7.1                                                         architecture.mmd                                                                  
classDiagram
class FlureeService
FlureeService : +baseUrl String
FlureeService : +ledger String
FlureeService : -_context$ Map~String, String~
FlureeService : +ensureLedgerExists() Future<void>
FlureeService : +fetchEvents() Future<List<CalendarEvent>>
FlureeService : +createEvent() Future<String>
FlureeService : +updateEvent() Future<void>
FlureeService : +archiveEvent() Future<void>
FlureeService : +deleteEvent() Future<void>

class FlureeCalendarApp
FlureeCalendarApp : +build() Widget

class CalendarPage
CalendarPage : +createState() State<CalendarPage>

class _CalendarPageState
_CalendarPageState : -_flureeService FlureeService
_CalendarPageState o-- FlureeService
_CalendarPageState : -_events Map~DateTime, List~CalendarEvent~~
_CalendarPageState : -_calendarFormat CalendarFormat
_CalendarPageState o-- CalendarFormat
_CalendarPageState : -_focusedDay DateTime
_CalendarPageState : -_selectedDay DateTime
_CalendarPageState : -_isLoading bool
_CalendarPageState : +initState() void
_CalendarPageState : -_normalizeDate() DateTime
_CalendarPageState : -_refreshEvents() Future<void>
_CalendarPageState : -_getEventsForDay() List<CalendarEvent>
_CalendarPageState : -_openEventDialog() Future<void>
_CalendarPageState : -_removeEvent() Future<void>
_CalendarPageState : +build() Widget

class CalendarEvent
CalendarEvent : +id String
CalendarEvent : +title String
CalendarEvent : +date DateTime
CalendarEvent : +creator String
CalendarEvent : +lastModifiedBy String?
CalendarEvent : +updatedAt DateTime
CalendarEvent : +status String
CalendarEvent : +toJson() Map<String, dynamic>

'''


## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
