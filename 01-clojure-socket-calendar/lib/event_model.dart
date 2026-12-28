/// Data model and JSON serialization logic for calendar events.
library event_model;

/// Represents a single scheduled event persisted to disk and synced over TCP.
class CalendarEvent {
  /// Unique identifier generated from the creation timestamp in milliseconds.
  ///
  /// Also serves as the base filename (`<id>.json`) on disk.
  final String id;

  /// Display title of the scheduled event.
  String title;

  /// Scheduled date for the event, normalized to midnight UTC.
  DateTime date;

  /// Name of the user who originally created the event.
  final String creator;

  /// Name of the user who most recently edited or moved the event, if any.
  String? lastModifiedBy;

  /// Timestamp recording when the event was created or last modified.
  DateTime updatedAt;

  /// Creates a [CalendarEvent] with required audit and scheduling metadata.
  CalendarEvent({
    required this.id,
    required this.title,
    required this.date,
    required this.creator,
    this.lastModifiedBy,
    required this.updatedAt,
  });

  /// Serializes this [CalendarEvent] into a JSON-compatible map.
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date.toIso8601String(),
        'creator': creator,
        'lastModifiedBy': lastModifiedBy,
        'updatedAt': updatedAt.toIso8601String(),
      };

  /// Reconstructs a [CalendarEvent] from a decoded JSON [json] map.
  ///
  /// Defaults [creator] to `'Unknown'` if missing from older JSON records.
  factory CalendarEvent.fromJson(Map<String, dynamic> json) => CalendarEvent(
        id: json['id'],
        title: json['title'],
        date: DateTime.parse(json['date']),
        creator: json['creator'] ?? 'Unknown',
        lastModifiedBy: json['lastModifiedBy'],
        updatedAt: DateTime.parse(json['updatedAt']),
      );
}

