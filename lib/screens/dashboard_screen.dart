import 'package:flutter/material.dart';
import '../widgets/stat_card.dart';
import '../widgets/activity_item.dart';
import '../services/database_service.dart';
import '../models/patient.dart';
import '../models/medication.dart';
import '../models/reminder.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DatabaseService _dbService = DatabaseService();
  late Future<List<Patient>> _patientsFuture;
  late Future<List<Medication>> _medicationsFuture;
  late Future<List<Reminder>> _remindersFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    _patientsFuture = _dbService.getPatients();
    _medicationsFuture = _dbService.getMedications();
    _remindersFuture = _dbService.getReminders();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: FutureBuilder(
          future: Future.wait(
              [_patientsFuture, _medicationsFuture, _remindersFuture]),
          builder: (context, AsyncSnapshot<List<dynamic>> snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(child: Text('Error loading data'));
            }

            final patients = snapshot.data![0] as List<Patient>;
            final medications = snapshot.data![1] as List<Medication>;
            final reminders = snapshot.data![2] as List<Reminder>;

            // Calculate statistics
            final lowStockItems = medications
                .where((med) => med.quantity <= med.minQuantity)
                .length;
            final upcomingRefills = reminders
                .where((reminder) =>
                    !reminder.isCompleted &&
                    reminder.dueDate.isAfter(DateTime.now()))
                .length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Overview',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 20),
                Row(
                  children: [
                    StatCard(
                      title: 'Total Patients',
                      value: patients.length.toString(),
                      icon: Icons.people,
                      color: Colors.green,
                    ),
                    SizedBox(width: 16),
                    StatCard(
                      title: 'Low Stock Items',
                      value: lowStockItems.toString(),
                      icon: Icons.warning,
                      color: Colors.orange,
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Row(
                  children: [
                    StatCard(
                      title: 'Upcoming Refills',
                      value: upcomingRefills.toString(),
                      icon: Icons.calendar_today,
                      color: Colors.green,
                    ),
                    SizedBox(width: 16),
                    StatCard(
                      title: 'Total Medications',
                      value: medications.length.toString(),
                      icon: Icons.medication,
                      color: Colors.purple,
                    ),
                  ],
                ),
                SizedBox(height: 24),
                Text(
                  'Recent Activity',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                Expanded(
                  child: _buildActivityList(medications, reminders),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildActivityList(
      List<Medication> medications, List<Reminder> reminders) {
    final lowStockMeds =
        medications.where((med) => med.quantity <= med.minQuantity).toList();
    final upcomingReminders = reminders
        .where((reminder) =>
            !reminder.isCompleted && reminder.dueDate.isAfter(DateTime.now()))
        .toList();

    if (lowStockMeds.isEmpty && upcomingReminders.isEmpty) {
      return Center(child: Text('No recent activity'));
    }

    return ListView(
      children: [
        ...lowStockMeds
            .take(3)
            .map((med) => ActivityItem(
                  title: med.name,
                  subtitle: 'Stock is low (${med.quantity} left)',
                ))
            .toList(),
        ...upcomingReminders
            .take(3)
            .map((reminder) => ActivityItem(
                  title: reminder.title,
                  subtitle:
                      'Due: ${reminder.dueDate.toString().substring(0, 10)}',
                ))
            .toList(),
      ],
    );
  }
}
