import 'package:flutter/material.dart';
import '../models/medication.dart';
import '../services/database_service.dart';
import '../services/fda_drug_service.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({Key? key}) : super(key: key);

  @override
  _InventoryScreenState createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final DatabaseService _dbService = DatabaseService();
  final FDADrugService _fdaService = FDADrugService();
  final TextEditingController _searchController = TextEditingController();

  List<Medication> _medications = [];
  List<Map<String, dynamic>> _drugSuggestions = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _loadMedications();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadMedications() async {
    final medications = await _dbService.getMedications();
    setState(() {
      _medications = medications;
    });
  }

  void _onSearchChanged() async {
    if (_searchController.text.length > 2) {
      setState(() {
        _isSearching = true;
      });

      final results = await _fdaService.searchDrugs(_searchController.text);

      setState(() {
        _drugSuggestions = results;
        _isSearching = false;
      });
    } else {
      setState(() {
        _drugSuggestions = [];
      });
    }
  }

  void _addMedicationFromSuggestion(Map<String, dynamic> drugData) async {
    final medication = Medication.fromFDAData(drugData);

    // Show dialog to enter quantity and expiry
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AddMedicationDialog(drugData: drugData),
    );

    if (result != null) {
      final newMedication = Medication(
        name: medication.name,
        genericName: medication.genericName,
        manufacturer: medication.manufacturer,
        substance: medication.substance,
        quantity: result['quantity'],
        minQuantity: result['minQuantity'],
        expiryDate: result['expiryDate'],
        fdaId: medication.fdaId,
      );

      await _dbService.addMedication(newMedication);
      _loadMedications(); // Refresh the list

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${medication.name} added to inventory')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medication Inventory'),
        backgroundColor: Colors.green[700],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Search FDA Drug Database',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _drugSuggestions = [];
                    });
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
            ),
          ),
          if (_isSearching) const LinearProgressIndicator(),
          if (_drugSuggestions.isNotEmpty)
            Expanded(
              child: ListView.builder(
                itemCount: _drugSuggestions.length,
                itemBuilder: (context, index) {
                  final drug = _drugSuggestions[index];
                  return ListTile(
                    leading: const Icon(Icons.medication),
                    title: Text(drug['name']),
                    subtitle: Text(drug['generic_name']),
                    trailing: IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: () => _addMedicationFromSuggestion(drug),
                    ),
                    onTap: () => _showDrugDetails(context, drug),
                  );
                },
              ),
            )
          else
            Expanded(
              child: _medications.isEmpty
                  ? const Center(child: Text('No medications in inventory'))
                  : ListView.builder(
                      itemCount: _medications.length,
                      itemBuilder: (context, index) {
                        final med = _medications[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          child: ListTile(
                            title: Text(med.name),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Generic: ${med.genericName}'),
                                Text('In stock: ${med.quantity}'),
                                Text('Min stock: ${med.minQuantity}'),
                                Text(
                                    'Expiry: ${med.expiryDate.year}-${med.expiryDate.month}-${med.expiryDate.day}'),
                                if (med.quantity <= med.minQuantity)
                                  Text(
                                    'LOW STOCK',
                                    style: TextStyle(
                                        color: Colors.red,
                                        fontWeight: FontWeight.bold),
                                  ),
                              ],
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => _editMedication(context, med),
                            ),
                            onLongPress: () =>
                                _showDrugAlerts(context, med.name),
                          ),
                        );
                      },
                    ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _searchController.clear();
          FocusScope.of(context).requestFocus(FocusNode());
          setState(() {
            _drugSuggestions = [];
          });
        },
        backgroundColor: Colors.green,
        child: const Icon(Icons.search),
      ),
    );
  }

  void _showDrugDetails(
      BuildContext context, Map<String, dynamic> drugData) async {
    final details = await _fdaService.getDrugDetails(drugData['id']);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(drugData['name']),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Generic Name: ${details['generic_name']}'),
              Text('Manufacturer: ${details['manufacturer']}'),
              Text('Substance: ${details['substance']}'),
              const SizedBox(height: 10),
              Text('Description: ${details['description']}'),
              const SizedBox(height: 10),
              Text('Purpose: ${details['purpose']}'),
              if (details['indications'] != null &&
                  details['indications'] != 'No indications information')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Text('Indications: ${details['indications']}'),
                  ],
                ),
              if (details['warnings'] != null &&
                  details['warnings'] != 'No warnings information')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Text('Warnings: ${details['warnings']}'),
                  ],
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () => _addMedicationFromSuggestion(drugData),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Add to Inventory'),
          ),
        ],
      ),
    );
  }

  void _showDrugAlerts(BuildContext context, String drugName) async {
    final alerts = await _fdaService.getDrugAlerts(drugName);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('FDA Alerts for $drugName'),
        content: alerts.isEmpty
            ? const Text('No recent FDA alerts for this medication')
            : SingleChildScrollView(
                child: Column(
                  children: alerts
                      .map((alert) => ListTile(
                            title: Text('Recall: ${alert['recall_number']}'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Reason: ${alert['reason']}'),
                                Text('Status: ${alert['status']}'),
                                Text('Date: ${alert['date']}'),
                              ],
                            ),
                          ))
                      .toList(),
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

  void _editMedication(BuildContext context, Medication medication) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Medication'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(labelText: 'Quantity'),
                keyboardType: TextInputType.number,
                controller:
                    TextEditingController(text: medication.quantity.toString()),
              ),
              TextField(
                decoration:
                    const InputDecoration(labelText: 'Minimum Quantity'),
                keyboardType: TextInputType.number,
                controller: TextEditingController(
                    text: medication.minQuantity.toString()),
              ),
              // More fields for editing
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              // Save edited medication
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${medication.name} updated')),
              );
              _loadMedications();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

// Dialog for adding new medication
class AddMedicationDialog extends StatefulWidget {
  final Map<String, dynamic> drugData;

  const AddMedicationDialog({Key? key, required this.drugData})
      : super(key: key);

  @override
  _AddMedicationDialogState createState() => _AddMedicationDialogState();
}

class _AddMedicationDialogState extends State<AddMedicationDialog> {
  final TextEditingController _quantityController =
      TextEditingController(text: '0');
  final TextEditingController _minQuantityController =
      TextEditingController(text: '5');
  DateTime _expiryDate = DateTime.now().add(const Duration(days: 365));

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add ${widget.drugData['name']}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Generic: ${widget.drugData['generic_name']}'),
            const SizedBox(height: 10),
            TextField(
              controller: _quantityController,
              decoration: const InputDecoration(labelText: 'Quantity'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: _minQuantityController,
              decoration: const InputDecoration(labelText: 'Minimum Quantity'),
              keyboardType: TextInputType.number,
            ),
            ListTile(
              title: const Text('Expiry Date'),
              subtitle: Text(
                  '${_expiryDate.year}-${_expiryDate.month}-${_expiryDate.day}'),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final selectedDate = await showDatePicker(
                  context: context,
                  initialDate: _expiryDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                );
                if (selectedDate != null) {
                  setState(() {
                    _expiryDate = selectedDate;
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
          onPressed: () {
            Navigator.pop(context, {
              'quantity': int.parse(_quantityController.text),
              'minQuantity': int.parse(_minQuantityController.text),
              'expiryDate': _expiryDate,
            });
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          child: const Text('Add'),
        ),
      ],
    );
  }
}
