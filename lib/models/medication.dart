class Medication {
  final int? id;
  final String name;
  final String genericName;
  final String? manufacturer;
  final String? substance;
  final int quantity;
  final int minQuantity;
  final DateTime expiryDate;
  final String? fdaId;

  Medication({
    this.id,
    required this.name,
    required this.genericName,
    this.manufacturer,
    this.substance,
    required this.quantity,
    required this.minQuantity,
    required this.expiryDate,
    this.fdaId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'genericName': genericName,
      'manufacturer': manufacturer,
      'substance': substance,
      'quantity': quantity,
      'minQuantity': minQuantity,
      'expiryDate': expiryDate.toIso8601String(),
      'fdaId': fdaId,
    };
  }

  factory Medication.fromMap(Map<String, dynamic> map) {
    return Medication(
      id: map['id'],
      name: map['name'],
      genericName: map['genericName'],
      manufacturer: map['manufacturer'],
      substance: map['substance'],
      quantity: map['quantity'],
      minQuantity: map['minQuantity'],
      expiryDate: DateTime.parse(map['expiryDate']),
      fdaId: map['fdaId'],
    );
  }

  // Create from FDA API response
  factory Medication.fromFDAData(Map<String, dynamic> drugData) {
    return Medication(
      name: drugData['name'] ?? 'Unknown',
      genericName: drugData['generic_name'] ?? drugData['name'] ?? 'Unknown',
      manufacturer: drugData['manufacturer'] ?? 'Unknown Manufacturer',
      substance: drugData['substance'] ?? 'Unknown Substance',
      quantity: 0, // Default values
      minQuantity: 5,
      expiryDate: DateTime.now().add(Duration(days: 365)),
      fdaId: drugData['id'],
    );
  }
}
