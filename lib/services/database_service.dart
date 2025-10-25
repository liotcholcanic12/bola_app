import '../models/patient.dart';
import '../models/medication.dart';
import '../models/reminder.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  // Simulate database with in-memory storage
  final List<Patient> _patients = [];
  final List<Medication> _medications = [];
  final List<Reminder> _reminders = [];

  Future<void> initialize() async {
    // Initialize with sample data
    _patients.addAll([
      Patient(
          id: 1,
          name: 'Ahmed Mohamed',
          phone: '0123456789',
          address: 'Cairo',
          medications: ['Amlodipine', 'Metformin']),
      Patient(
          id: 2,
          name: 'Lina Salah',
          phone: '0112345678',
          address: 'Giza',
          medications: ['Insulin Glargine', 'Metformin']),
    ]);

    _medications.addAll([
      Medication(
          id: 1,
          name: 'Amlodipine',
          genericName: 'Amlodipine Besylate',
          manufacturer: 'Various Manufacturers',
          substance: 'Amlodipine',
          quantity: 25,
          minQuantity: 10,
          expiryDate: DateTime(2024, 12, 1),
          fdaId: null),
      Medication(
          id: 2,
          name: 'Metformin',
          genericName: 'Metformin Hydrochloride',
          manufacturer: 'Various Manufacturers',
          substance: 'Metformin',
          quantity: 15,
          minQuantity: 5,
          expiryDate: DateTime(2025, 3, 15),
          fdaId: null),
    ]);

    _reminders.addAll([
      Reminder(
          id: 1,
          title: 'Ahmed Mohamed - Amlodipine refill',
          dueDate: DateTime.now().add(const Duration(days: 3)),
          isCompleted: false),
      Reminder(
          id: 2,
          title: 'Lina Salah - Insulin delivery',
          dueDate: DateTime.now().add(const Duration(days: 1)),
          isCompleted: false),
    ]);
  }

  // Patient methods
  Future<List<Patient>> getPatients() async {
    return _patients;
  }

  Future<int> addPatient(Patient patient) async {
    final newId = _patients.isEmpty ? 1 : _patients.last.id! + 1;
    _patients.add(Patient(
        id: newId,
        name: patient.name,
        phone: patient.phone,
        address: patient.address,
        medications: patient.medications));
    return newId;
  }

  Future<int> updatePatient(Patient patient) async {
    final index = _patients.indexWhere((p) => p.id == patient.id);
    if (index != -1) {
      _patients[index] = patient;
      return 1;
    }
    return 0;
  }

  Future<int> deletePatient(int id) async {
    final index = _patients.indexWhere((p) => p.id == id);
    if (index != -1) {
      _patients.removeAt(index);
      return 1;
    }
    return 0;
  }

  // Medication methods
  Future<List<Medication>> getMedications() async {
    return _medications;
  }

  Future<int> addMedication(Medication medication) async {
    final newId = _medications.isEmpty ? 1 : _medications.last.id! + 1;
    _medications.add(Medication(
        id: newId,
        name: medication.name,
        genericName: medication.genericName,
        manufacturer: medication.manufacturer,
        substance: medication.substance,
        quantity: medication.quantity,
        minQuantity: medication.minQuantity,
        expiryDate: medication.expiryDate,
        fdaId: medication.fdaId));
    return newId;
  }

  Future<int> updateMedication(Medication medication) async {
    final index = _medications.indexWhere((m) => m.id == medication.id);
    if (index != -1) {
      _medications[index] = medication;
      return 1;
    }
    return 0;
  }

  // Reminder methods
  Future<List<Reminder>> getReminders() async {
    return _reminders;
  }

  Future<int> addReminder(Reminder reminder) async {
    final newId = _reminders.isEmpty ? 1 : _reminders.last.id! + 1;
    _reminders.add(Reminder(
        id: newId,
        title: reminder.title,
        dueDate: reminder.dueDate,
        isCompleted: reminder.isCompleted));
    return newId;
  }

  Future<int> updateReminder(Reminder reminder) async {
    final index = _reminders.indexWhere((r) => r.id == reminder.id);
    if (index != -1) {
      _reminders[index] = reminder;
      return 1;
    }
    return 0;
  }

  Future<int> deleteReminder(int id) async {
    final index = _reminders.indexWhere((r) => r.id == id);
    if (index != -1) {
      _reminders.removeAt(index);
      return 1;
    }
    return 0;
  }
}
