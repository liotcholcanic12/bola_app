import 'package:flutter/material.dart';
import '../models/reminder.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({Key? key}) : super(key: key);

  @override
  _RemindersScreenState createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final DatabaseService _dbService = DatabaseService();
  final NotificationService _notificationService = NotificationService();
  final List<Reminder> _reminders = [];

  @override
  void initState() {
    super.initState();
    _loadReminders();
    _initializeNotifications();
  }

  Future<void> _initializeNotifications() async {
    await _notificationService.initialize();
  }

  void _loadReminders() async {
    final reminders = await _dbService.getReminders();
    setState(() {
      _reminders.clear();
      _reminders.addAll(reminders);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medication Reminders'),
        backgroundColor: Colors.green[700],
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Upcoming Reminders',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: _reminders.isEmpty
                ? const Center(child: Text('No reminders set'))
                : ListView.builder(
                    itemCount: _reminders.length,
                    itemBuilder: (context, index) {
                      final reminder = _reminders[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        child: ListTile(
                          title: Text(reminder.title),
                          subtitle: Text(
                              'Due: ${reminder.dueDate.year}-${reminder.dueDate.month}-${reminder.dueDate.day}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.notifications_active),
                                onPressed: () {
                                  _scheduleNotification(reminder);
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () {
                                  _deleteReminder(reminder);
                                },
                              ),
                            ],
                          ),
                          onTap: () {
                            _editReminder(context, reminder);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _addNewReminder(context);
        },
        backgroundColor: Colors.green,
        child: const Icon(Icons.add_alarm),
      ),
    );
  }

  void _scheduleNotification(Reminder reminder) {
    _notificationService.scheduleNotification(
      reminder.id ?? 0,
      'Pharmacy Reminder',
      reminder.title,
      reminder.dueDate,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Notification scheduled for ${reminder.title}')),
    );
  }

  void _deleteReminder(Reminder reminder) async {
    if (reminder.id != null) {
      await _dbService.deleteReminder(reminder.id!);
      _loadReminders();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reminder deleted')),
      );
    }
  }

  void _addNewReminder(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddReminderDialog(
        onReminderAdded: () {
          _loadReminders();
        },
      ),
    );
  }

  void _editReminder(BuildContext context, Reminder reminder) {
    showDialog(
      context: context,
      builder: (context) => AddReminderDialog(
        reminder: reminder,
        onReminderAdded: () {
          _loadReminders();
        },
      ),
    );
  }
}

// Dialog for adding/editing reminders
class AddReminderDialog extends StatefulWidget {
  final Reminder? reminder;
  final Function onReminderAdded;

  const AddReminderDialog({
    Key? key,
    this.reminder,
    required this.onReminderAdded,
  }) : super(key: key);

  @override
  _AddReminderDialogState createState() => _AddReminderDialogState();
}

class _AddReminderDialogState extends State<AddReminderDialog> {
  final TextEditingController _titleController = TextEditingController();
  DateTime _dueDate = DateTime.now().add(const Duration(days: 1));
  final DatabaseService _dbService = DatabaseService();

  @override
  void initState() {
    super.initState();
    if (widget.reminder != null) {
      _titleController.text = widget.reminder!.title;
      _dueDate = widget.reminder!.dueDate;
    }
  }

  void _saveReminder() async {
    if (_titleController.text.isEmpty) return;

    if (widget.reminder != null) {
      // Update existing reminder
      final updatedReminder = Reminder(
        id: widget.reminder!.id,
        title: _titleController.text,
        dueDate: _dueDate,
        isCompleted: widget.reminder!.isCompleted,
      );

// Around line 196 - Add new reminder
      final newReminder = Reminder(
        id: null,
        title: _titleController.text,
        dueDate: _dueDate,
        isCompleted: false,
      );
      await _dbService.addReminder(newReminder);
    }

    widget.onReminderAdded();
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              'Reminder ${widget.reminder != null ? 'updated' : 'added'} successfully')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title:
          Text(widget.reminder != null ? 'Edit Reminder' : 'Add New Reminder'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Reminder Title',
                hintText: 'E.g., Patient X needs Y medication refill',
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Due Date'),
              subtitle:
                  Text('${_dueDate.year}-${_dueDate.month}-${_dueDate.day}'),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final selectedDate = await showDatePicker(
                  context: context,
                  initialDate: _dueDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (selectedDate != null) {
                  setState(() {
                    _dueDate = selectedDate;
                  });
                }
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              title: const Text('Due Time'),
              subtitle: Text(
                  '${_dueDate.hour}:${_dueDate.minute.toString().padLeft(2, '0')}'),
              trailing: const Icon(Icons.access_time),
              onTap: () async {
                final selectedTime = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.fromDateTime(_dueDate),
                );
                if (selectedTime != null) {
                  setState(() {
                    _dueDate = DateTime(
                      _dueDate.year,
                      _dueDate.month,
                      _dueDate.day,
                      selectedTime.hour,
                      selectedTime.minute,
                    );
                  });
                }
              },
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
          onPressed: _saveReminder,
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          child: Text(widget.reminder != null ? 'Update' : 'Add'),
        ),
      ],
    );
  }
}
