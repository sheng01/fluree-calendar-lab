/// {@category Storage & Networking}
/// Direct HTTP client for transacting and querying [CalendarEvent] entities in Fluree v4.
library fluree_service;

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'event_model.dart';

/// Communicates directly with a Fluree DB v4 HTTP server (`transact` and `query`).
class FlureeService {
  /// Base Fluree API URL (for example, `'http://localhost:8090/v1/fluree'`).
  final String baseUrl;

  /// Target ledger name (for example, `'calendar:demo'`).
  final String ledger;

  /// Shared JSON-LD context mapping the `cal` prefix to a valid namespace IRI.
  static const Map<String, String> _context = {
    'cal': 'http://example.org',
  };

  /// Creates a [FlureeService] targeting [baseUrl] and [ledger].
  FlureeService({required this.baseUrl, required this.ledger});

  /// Creates the [ledger] on the Fluree server if it does not already exist.
  ///
  /// Safe to call on startup; ignores errors if the ledger already exists.
  Future<void> ensureLedgerExists() async {
    final payload = {
      'ledger': ledger,
      '@context': _context,
      'insert': [
        {
          '@id': 'cal:ledger-init',
          '@type': 'cal:Metadata',
          'cal:initializedAt': DateTime.now().toIso8601String(),
        }
      ],
    };

    await http.post(
      Uri.parse('$baseUrl/create'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
  }

  /// Queries Fluree for all active [CalendarEvent] entities in [ledger].
  Future<List<CalendarEvent>> fetchEvents() async {
    final payload = {
      'from': ledger,
      '@context': _context,
      'where': {
        '@id': '?s',
        '@type': 'cal:Event',
        'cal:id': '?id',
        'cal:title': '?title',
        'cal:startTime': '?startTime',
        'cal:creator': '?creator',
        'cal:status': 'active',
      },
      'select': {
        '?s': ['*']
      },
    };

    final response = await http.post(
      Uri.parse('$baseUrl/query'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final List<dynamic> rows = jsonDecode(response.body) as List<dynamic>;
      return rows
          .map((row) => CalendarEvent.fromJson(row as Map<String, dynamic>))
          .toList();
    } else if (response.statusCode == 400 &&
        response.body.contains('does not exist')) {
      await ensureLedgerExists();
      return [];
    } else {
      throw Exception('Failed to query events: ${response.body}');
    }
  }

  /// Inserts a new [CalendarEvent] into [ledger] via `/transact`.
  Future<String> createEvent(CalendarEvent event) async {
    final payload = {
      'ledger': ledger,
      '@context': _context,
      'insert': [
        {
          '@id': 'cal:event-${event.id}',
          '@type': 'cal:Event',
          'cal:id': event.id,
          'cal:title': event.title,
          'cal:startTime': event.date.toIso8601String(),
          'cal:creator': event.creator,
          'cal:updatedAt': event.updatedAt.toIso8601String(),
          'cal:status': event.status,
        }
      ],
    };

    final response = await http.post(
      Uri.parse('$baseUrl/transact'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return 'Event created successfully.';
    } else {
      throw Exception('Failed to create event: ${response.body}');
    }
  }

  /// Updates an existing [CalendarEvent] by retracting old values and inserting new ones.
  Future<void> updateEvent(CalendarEvent event) async {
    final subjectId = 'cal:event-${event.id}';
    final payload = {
      'ledger': ledger,
      '@context': _context,
      'where': {
        '@id': subjectId,
        'cal:title': '?oldTitle',
        'cal:startTime': '?oldDate',
        'cal:updatedAt': '?oldUpdated',
      },
      'delete': {
        '@id': subjectId,
        'cal:title': '?oldTitle',
        'cal:startTime': '?oldDate',
        'cal:updatedAt': '?oldUpdated',
      },
      'insert': {
        '@id': subjectId,
        'cal:title': event.title,
        'cal:startTime': event.date.toIso8601String(),
        'cal:lastModifiedBy': event.lastModifiedBy ?? event.creator,
        'cal:updatedAt': event.updatedAt.toIso8601String(),
      },
    };

    final response = await http.post(
      Uri.parse('$baseUrl/transact'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to update event: ${response.body}');
    }
  }

  /// Marks the event matching [id] as `'archived'` so it stays in ledger history.
  Future<void> archiveEvent(String id) async {
    final subjectId = 'cal:event-$id';
    final payload = {
      'ledger': ledger,
      '@context': _context,
      'where': {
        '@id': subjectId,
        'cal:status': '?oldStatus',
      },
      'delete': {
        '@id': subjectId,
        'cal:status': '?oldStatus',
      },
      'insert': {
        '@id': subjectId,
        'cal:status': 'archived',
      },
    };

    final response = await http.post(
      Uri.parse('$baseUrl/transact'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to archive event: ${response.body}');
    }
  }

  /// Retracts all triples for the event matching [id] from current ledger state.
  Future<void> deleteEvent(String id) async {
    final subjectId = 'cal:event-$id';
    final payload = {
      'ledger': ledger,
      '@context': _context,
      'where': {
        '@id': subjectId,
        '?p': '?o',
      },
      'delete': {
        '@id': subjectId,
        '?p': '?o',
      },
    };

    final response = await http.post(
      Uri.parse('$baseUrl/transact'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to delete event: ${response.body}');
    }
  }
}

