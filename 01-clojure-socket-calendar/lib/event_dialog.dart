/// Modal dialog UI for creating, editing, and rescheduling [CalendarEvent] items.
library event_dialog;

import 'package:flutter/material.dart';
import 'event_model.dart';

/// Displays a modal [AlertDialog] to create a new event or modify [existingEvent].
///
/// Pre-fills fields using [initialDate] or [existingEvent] metadata. Validates
/// that both title and user name are non-empty before invoking [onSave].
Future<void> showEventDialog({
  required BuildContext context,
  required DateTime initialDate,
  CalendarEvent? existingEvent,
  required Future<void> Function(String title, DateTime date, String userName)
      onSave,
}) async {
  final titleController =
      TextEditingController(text: existingEvent?.title ?? '');
  final userController =
      TextEditingController(text: existingEvent?.creator ?? '');
  DateTime pickedDate = existingEvent?.date ?? initialDate;
  String? errorMessage;

  await showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(
                existingEvent == null ? 'Create Event' : 'Edit / Move Event'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (existingEvent != null) ...[
                    Text(
                      'File: ${existingEvent.id}.json\nCreated by: ${existingEvent.creator}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Event Title *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: userController,
                    decoration: InputDecoration(
                      labelText: existingEvent == null
                          ? 'Creator Name *'
                          : 'Modified By (Your Name) *',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Date: ${pickedDate.toLocal().toString().split(' ')}'),
                      TextButton.icon(
                        icon: const Icon(Icons.calendar_today, size: 18),
                        label: const Text('Move Date'),
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: pickedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (date != null) {
                            setDialogState(() => pickedDate = date);
                          }
                        },
                      ),
                    ],
                  ),
                  if (errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        errorMessage!,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final title = titleController.text.trim();
                  final user = userController.text.trim();

                  if (title.isEmpty || user.isEmpty) {
                    setDialogState(() {
                      errorMessage = 'Both title and name are required.';
                    });
                    return;
                  }

                  await onSave(title, pickedDate, user);
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      );
    },
  );
}

