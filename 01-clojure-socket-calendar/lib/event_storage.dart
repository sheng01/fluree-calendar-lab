/// Local JSON file storage and Clojure TCP socket synchronization services.
library event_storage;

import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'event_model.dart';

/// TCP socket client that forwards event payloads to a Clojure backend server.
class CalendarSocketClient {
  /// Hostname or IP address of the target Clojure socket server.
  final String host;

  /// TCP port number on which the socket server is listening.
  final int port;

  /// Creates a [CalendarSocketClient] configured for [host] and [port].
  CalendarSocketClient(this.host, this.port);

  /// Encodes [message] as a newline-delimited JSON string and sends it over TCP.
  ///
  /// Logs connection status, server responses, and socket errors to stdout.
  Future<void> sendMessage(Map<String, dynamic> message) async {
    try {
      final socket = await Socket.connect(host, port);
      print('Connected to: ${socket.remoteAddress.address}:${socket.remotePort}');

      String jsonMessage = jsonEncode(message);
      socket.write(jsonMessage);
      socket.writeln();

      socket.listen((data) {
        print('Response from Clojure: ${utf8.decode(data)}');
      }, onDone: () {
        print('Server left.');
        socket.destroy();
      });
    } catch (e) {
      print('Error: $e');
    }
  }
}

/// Manages local JSON persistence, archiving, and remote sync for [CalendarEvent]s.
class EventFileStorage {
  /// Socket client notified whenever an event is saved locally.
  final CalendarSocketClient socketClient;

  /// Creates an [EventFileStorage] instance wired to [socketClient].
  EventFileStorage(this.socketClient);

  /// Returns the active `calendar_events` directory, creating it if needed.
  Future<Directory> get _eventsDir async {
    final baseDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${baseDir.path}/calendar_events');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Returns the `calendar_archive` directory, creating it if needed.
  Future<Directory> get _archiveDir async {
    final baseDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${baseDir.path}/calendar_archive');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Reads and parses all valid `.json` event files from [_eventsDir].
  ///
  /// Silently skips any malformed or unreadable JSON files.
  Future<List<CalendarEvent>> loadAllEvents() async {
    final dir = await _eventsDir;
    final List<CalendarEvent> loaded = [];

    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final content = await entity.readAsString();
          loaded.add(CalendarEvent.fromJson(jsonDecode(content)));
        } catch (_) {
          // Skip corrupted files
        }
      }
    }
    return loaded;
  }

  /// Writes [event] as `<id>.json` in [_eventsDir] and pushes it via [socketClient].
  Future<void> saveEventFile(CalendarEvent event) async {
    final dir = await _eventsDir;
    final file = File('${dir.path}/${event.id}.json');
    await file.writeAsString(jsonEncode(event.toJson()));

    Map<String, dynamic> eventMessage = {
      "action": "create_event",
      "data": {
        "id": event.id,
        "title": event.title,
        "creator": event.creator,
        "start_time": event.date.toIso8601String(),
        "end_time": event.date.add(Duration(hours: 1)).toIso8601String()
      }
    };
    print("Sending event message: $eventMessage");

    await socketClient.sendMessage(eventMessage);
  }

  /// Moves the JSON file for [event] from [_eventsDir] into [_archiveDir].
  Future<void> archiveEventFile(CalendarEvent event) async {
    final activeDir = await _eventsDir;
    final archiveDir = await _archiveDir;
    final sourceFile = File('${activeDir.path}/${event.id}.json');

    if (await sourceFile.exists()) {
      await sourceFile.rename('${archiveDir.path}/${event.id}.json');
    }
  }

  /// Permanently deletes the JSON file for [event] from [_eventsDir].
  Future<void> deleteEventFilePermanently(CalendarEvent event) async {
    final activeDir = await _eventsDir;
    final file = File('${activeDir.path}/${event.id}.json');
    if (await file.exists()) {
      await file.delete();
    }
  }
}

