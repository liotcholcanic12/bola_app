class Patient {
  final int? id;
  final String name;
  final String phone;
  final String address;
  final List<String> medications;

  Patient({
    this.id,
    required this.name,
    required this.phone,
    required this.address,
    required this.medications,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'address': address,
      'medications': medications.join(','),
    };
  }

  factory Patient.fromMap(Map<String, dynamic> map) {
    return Patient(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      address: map['address'],
      medications: map['medications']?.toString().split(',') ?? [],
    );
  }
}
