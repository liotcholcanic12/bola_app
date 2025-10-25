import 'package:flutter/material.dart';
import '../models/patient.dart';
import '../services/database_service.dart';
import '../services/fda_drug_service.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({Key? key}) : super(key: key);

  @override
  _PatientsScreenState createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  final DatabaseService _dbService = DatabaseService();
  final FDADrugService _fdaService = FDADrugService();
  final TextEditingController _searchController = TextEditingController();

  List<Patient> _patients = [];
  List<Patient> _filteredPatients = [];

  @override
  void initState() {
    super.initState();
    _loadPatients();
    _searchController.addListener(_filterPatients);
  }

  void _loadPatients() async {
    final patients = await _dbService.getPatients();
    setState(() {
      _patients = patients;
      _filteredPatients = patients;
    });
  }

  void _filterPatients() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredPatients = _patients
          .where((patient) =>
              patient.name.toLowerCase().contains(query) ||
              patient.medications
                  .any((med) => med.toLowerCase().contains(query)) ||
              patient.address.toLowerCase().contains(query))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Patients'),
        backgroundColor: Colors.green[700],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Search Patients',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
            ),
          ),
          Expanded(
            child: _filteredPatients.isEmpty
                ? const Center(child: Text('No patients found'))
                : ListView.builder(
                    itemCount: _filteredPatients.length,
                    itemBuilder: (context, index) {
                      return _buildPatientCard(_filteredPatients[index]);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addNewPatient(context),
        backgroundColor: Colors.green,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildPatientCard(Patient patient) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ExpansionTile(
        title: Text(patient.name),
        subtitle: Text(patient.phone),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Address: ${patient.address}'),
                const SizedBox(height: 10),
                const Text('Medications:'),
                ...patient.medications
                    .map((med) => Padding(
                          padding: const EdgeInsets.only(left: 16.0, top: 4),
                          child: Row(
                            children: [
                              Text('• $med'),
                              IconButton(
                                icon: const Icon(Icons.info_outline, size: 18),
                                onPressed: () => _showDrugInfo(context, med),
                              ),
                            ],
                          ),
                        ))
                    .toList(),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () =>
                      _showDrugEvents(context, patient.medications),
                  style:
                      ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  child: const Text('Check FDA Reports'),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () => _setRefillReminder(context, patient),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                  child: const Text('Set Refill Reminder'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showDrugInfo(BuildContext context, String drugName) async {
    final results = await _fdaService.searchDrugs(drugName);
    if (results.isNotEmpty) {
      final details = await _fdaService.getDrugDetails(results.first['id']);
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(drugName),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (details['generic_name'] != null)
                  Text('Generic Name: ${details['generic_name']}'),
                if (details['description'] != null)
                  Text('Description: ${details['description']}'),
                if (details['purpose'] != null)
                  Text('Purpose: ${details['purpose']}'),
                if (details['indications'] != null &&
                    details['indications'] != 'No indications information')
                  Text('Indications: ${details['indications']}'),
                if (details['warnings'] != null &&
                    details['warnings'] != 'No warnings information')
                  Text('Warnings: ${details['warnings']}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  void _showDrugEvents(BuildContext context, List<String> medications) async {
    if (medications.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No medications to check')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('FDA Reports'),
        content: FutureBuilder<List<Map<String, dynamic>>>(
          future: _fdaService.getDrugEvents(medications.first),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError ||
                snapshot.data == null ||
                snapshot.data!.isEmpty) {
              return const Text('No recent FDA reports for these medications');
            }

            return SingleChildScrollView(
              child: Column(
                children: snapshot.data!
                    .map((event) => ListTile(
                          title: Text(event['type']),
                          subtitle: Text(
                              'Date: ${event['date']}\nReactions: ${event['reactions']}'),
                        ))
                    .toList(),
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _setRefillReminder(BuildContext context, Patient patient) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Refill Reminder'),
        content:
            Text('Set a reminder for ${patient.name}\'s medication refill?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              // Add reminder logic here
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Reminder set for ${patient.name}')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Set Reminder'),
          ),
        ],
      ),
    );
  }

  void _addNewPatient(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddPatientDialog(
        onPatientAdded: () {
          _loadPatients(); // Refresh the list
        },
      ),
    );
  }
}

// Dialog for adding new patient
class AddPatientDialog extends StatefulWidget {
  final Function onPatientAdded;

  const AddPatientDialog({Key? key, required this.onPatientAdded})
      : super(key: key);

  @override
  _AddPatientDialogState createState() => _AddPatientDialogState();
}

class _AddPatientDialogState extends State<AddPatientDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _medicationController = TextEditingController();
  final List<String> _medications = [];
  final DatabaseService _dbService = DatabaseService();

  void _addMedication() {
    if (_medicationController.text.isNotEmpty) {
      setState(() {
        _medications.add(_medicationController.text);
        _medicationController.clear();
      });
    }
  }

  void _savePatient() async {
    if (_nameController.text.isEmpty) return;

    final patient = Patient(
      id: null,
      name: _nameController.text,
      phone: _phoneController.text,
      address: _addressController.text,
      medications: _medications,
    );

    await _dbService.addPatient(patient);
    widget.onPatientAdded();
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${_nameController.text} added successfully')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Patient'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: 'Phone Number'),
              keyboardType: TextInputType.phone,
            ),
            TextField(
              controller: _addressController,
              decoration: const InputDecoration(labelText: 'Address'),
            ),
            const SizedBox(height: 16),
            const Text('Medications:'),
            ..._medications
                .map((med) => ListTile(
                      title: Text(med),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: () {
                          setState(() {
                            _medications.remove(med);
                          });
                        },
                      ),
                    ))
                .toList(),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _medicationController,
                    decoration:
                        const InputDecoration(labelText: 'Add Medication'),
                    onSubmitted: (_) => _addMedication(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: _addMedication,
                ),
              ],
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
          onPressed: _savePatient,
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
