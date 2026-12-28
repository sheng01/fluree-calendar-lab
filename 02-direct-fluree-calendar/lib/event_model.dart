/// {@category Data Model}
/// Data model and JSON-LD serialization logic for Fluree-backed calendar events.
library event_model;

/// Represents a scheduled event stored as a JSON-LD entity in Fluree.
class CalendarEvent {
  /// Unique identifier generated from the creation timestamp in milliseconds.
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

  /// Lifecycle status of the event (`"active"` or `"archived"`).
  String status;

  /// Creates a [CalendarEvent] with optional audit fields defaulting to now.
  CalendarEvent({
    required this.id,
    required this.title,
    required this.date,
    required this.creator,
    this.lastModifiedBy,
    DateTime? updatedAt,
    this.status = 'active',
  }) : updatedAt = updatedAt ?? DateTime.now();

  /// Serializes this [CalendarEvent] into a JSON-compatible map.
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date.toIso8601String(),
        'creator': creator,
        'lastModifiedBy': lastModifiedBy,
        'updatedAt': updatedAt.toIso8601String(),
        'status': status,
      };

  /// Reconstructs a [CalendarEvent] from a Fluree query result or JSON map.
  ///
  /// Accepts both `cal:` prefixed JSON-LD keys and unprefixed keys.
  factory CalendarEvent.fromJson(Map<String, dynamic> json) {
    final rawId = (json['cal:id'] ?? json['id'] ?? '').toString();
    final rawDate = (json['cal:startTime'] ?? json['date']).toString();
    final rawUpdated = json['cal:updatedAt'] ?? json['updatedAt'];

    return CalendarEvent(
      id: rawId,
      title: (json['cal:title'] ?? json['title'] ?? 'Untitled').toString(),
      date: DateTime.parse(rawDate),
      creator: (json['cal:creator'] ?? json['creator'] ?? 'Unknown').toString(),
      lastModifiedBy:
          (json['cal:lastModifiedBy'] ?? json['lastModifiedBy'])?.toString(),
      updatedAt:
          rawUpdated != null ? DateTime.parse(rawUpdated.toString()) : null,
      status: (json['cal:status'] ?? json['status'] ?? 'active').toString(),
    );
  }
}

