import 'dart:convert';
import 'package:http/http.dart' as http;

class FDADrugService {
  static final FDADrugService _instance = FDADrugService._internal();
  factory FDADrugService() => _instance;
  FDADrugService._internal();

  static const String baseUrl = 'https://api.fda.gov/drug/';
  static const String labelEndpoint = 'label.json';
  static const String eventEndpoint = 'event.json';
  static const String enforcementEndpoint = 'enforcement.json';

  // Search for drugs using FDA API
  Future<List<Map<String, dynamic>>> searchDrugs(String query) async {
    try {
      final response = await http.get(
        Uri.parse(
            '$baseUrl$labelEndpoint?search=openfda.generic_name:"$query"&limit=20'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['results'] as List<dynamic>? ?? [];

        return results.map((drug) {
          final openfda = drug['openfda'] as Map<String, dynamic>? ?? {};
          return {
            'id': drug['id'] ?? '',
            'name': _getFirstValue(openfda['brand_name']) ??
                _getFirstValue(openfda['generic_name']) ??
                'Unknown Drug',
            'generic_name':
                _getFirstValue(openfda['generic_name']) ?? 'Unknown Generic',
            'manufacturer': _getFirstValue(openfda['manufacturer_name']) ??
                'Unknown Manufacturer',
            'substance': _getFirstValue(openfda['substance_name']) ??
                'Unknown Substance',
            'description': drug['description'] != null
                ? (drug['description'] is List
                    ? drug['description'].join(', ')
                    : drug['description'].toString())
                : 'No description available',
            'purpose': drug['purpose'] != null
                ? (drug['purpose'] is List
                    ? drug['purpose'].join(', ')
                    : drug['purpose'].toString())
                : 'No purpose information',
          };
        }).toList();
      } else {
        throw Exception('Failed to search drugs: ${response.statusCode}');
      }
    } catch (e) {
      // Fallback to local drug list
      return _getLocalDrugs(query);
    }
  }

  // Get drug details by ID
  Future<Map<String, dynamic>> getDrugDetails(String drugId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl$labelEndpoint?search=id:"$drugId"'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['results'] as List<dynamic>?;

        if (results != null && results.isNotEmpty) {
          final drug = results.first;
          final openfda = drug['openfda'] as Map<String, dynamic>? ?? {};

          return {
            'id': drug['id'] ?? '',
            'name': _getFirstValue(openfda['brand_name']) ??
                _getFirstValue(openfda['generic_name']) ??
                'Unknown Drug',
            'generic_name':
                _getFirstValue(openfda['generic_name']) ?? 'Unknown Generic',
            'manufacturer': _getFirstValue(openfda['manufacturer_name']) ??
                'Unknown Manufacturer',
            'substance': _getFirstValue(openfda['substance_name']) ??
                'Unknown Substance',
            'description': drug['description'] != null
                ? (drug['description'] is List
                    ? drug['description'].join(', ')
                    : drug['description'].toString())
                : 'No description available',
            'purpose': drug['purpose'] != null
                ? (drug['purpose'] is List
                    ? drug['purpose'].join(', ')
                    : drug['purpose'].toString())
                : 'No purpose information',
            'indications': drug['indications_and_usage'] != null
                ? (drug['indications_and_usage'] is List
                    ? drug['indications_and_usage'].join(', ')
                    : drug['indications_and_usage'].toString())
                : 'No indications information',
            'warnings': drug['warnings'] != null
                ? (drug['warnings'] is List
                    ? drug['warnings'].join(', ')
                    : drug['warnings'].toString())
                : 'No warnings information',
            'adverse_reactions': drug['adverse_reactions'] != null
                ? (drug['adverse_reactions'] is List
                    ? drug['adverse_reactions'].join(', ')
                    : drug['adverse_reactions'].toString())
                : 'No adverse reactions information',
          };
        }
      }
      return {'error': 'Failed to get drug details'};
    } catch (e) {
      return {'error': 'Failed to fetch drug details'};
    }
  }

  // Get drug recalls and safety alerts
  Future<List<Map<String, dynamic>>> getDrugAlerts(String drugName) async {
    try {
      final response = await http.get(
        Uri.parse(
            '$baseUrl$enforcementEndpoint?search=product_description:"$drugName"&limit=10'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['results'] as List<dynamic>? ?? [];

        return results.map((alert) {
          return {
            'recall_number': alert['recall_number'] ?? 'N/A',
            'reason': alert['reason_for_recall'] ?? 'No reason provided',
            'status': alert['status'] ?? 'Unknown status',
            'distribution':
                alert['distribution_pattern'] ?? 'Unknown distribution',
            'date': alert['recall_initiation_date'] ?? 'Unknown date',
          };
        }).toList();
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  // Get drug events (side effects, etc.)
  Future<List<Map<String, dynamic>>> getDrugEvents(String drugName) async {
    try {
      final response = await http.get(
        Uri.parse(
            '$baseUrl$eventEndpoint?search=patient.drug.openfda.generic_name:"$drugName"&limit=5'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['results'] as List<dynamic>? ?? [];

        return results.map((event) {
          return {
            'type': event['transmissiondate'] != null
                ? 'Event Report'
                : 'Unknown Type',
            'date': event['transmissiondate'] ?? 'Unknown date',
            'reactions':
                event['patient'] != null && event['patient']['reaction'] != null
                    ? (event['patient']['reaction'] is List
                        ? event['patient']['reaction']
                            .map((r) => r['reactionmeddrapt'])
                            .join(', ')
                        : 'No reactions reported')
                    : 'No reactions reported',
          };
        }).toList();
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  // Helper method to get first value from FDA API arrays
  String? _getFirstValue(dynamic data) {
    if (data is List && data.isNotEmpty) {
      return data.first.toString();
    }
    return null;
  }

  // Local drug database fallback
  List<Map<String, dynamic>> _getLocalDrugs(String query) {
    final List<Map<String, dynamic>> commonDrugs = [
      {
        'id': 'local_001',
        'name': 'Amlodipine',
        'generic_name': 'Amlodipine Besylate',
        'manufacturer': 'Various Manufacturers',
        'substance': 'Amlodipine',
        'description':
            'Calcium channel blocker used to treat high blood pressure and coronary artery disease',
        'purpose': 'Hypertension, Angina',
      },
      {
        'id': 'local_002',
        'name': 'Metformin',
        'generic_name': 'Metformin Hydrochloride',
        'manufacturer': 'Various Manufacturers',
        'substance': 'Metformin',
        'description': 'Oral antidiabetic drug for type 2 diabetes',
        'purpose': 'Type 2 Diabetes',
      },
      {
        'id': 'local_003',
        'name': 'Atorvastatin',
        'generic_name': 'Atorvastatin Calcium',
        'manufacturer': 'Various Manufacturers',
        'substance': 'Atorvastatin',
        'description': 'Statin medication used to lower lipid levels',
        'purpose': 'Hyperlipidemia',
      },
      {
        'id': 'local_004',
        'name': 'Aspirin',
        'generic_name': 'Acetylsalicylic Acid',
        'manufacturer': 'Various Manufacturers',
        'substance': 'Aspirin',
        'description':
            'NSAID used to treat pain, fever, inflammation, and prevent blood clots',
        'purpose': 'Pain, Fever, Inflammation, Antiplatelet',
      },
      {
        'id': 'local_005',
        'name': 'Levothyroxine',
        'generic_name': 'Levothyroxine Sodium',
        'manufacturer': 'Various Manufacturers',
        'substance': 'Levothyroxine',
        'description': 'Thyroid hormone used to treat hypothyroidism',
        'purpose': 'Hypothyroidism',
      },
      {
        'id': 'local_006',
        'name': 'Omeprazole',
        'generic_name': 'Omeprazole',
        'manufacturer': 'Various Manufacturers',
        'substance': 'Omeprazole',
        'description':
            'Proton pump inhibitor used to treat GERD and stomach ulcers',
        'purpose': 'GERD, Ulcers',
      },
      {
        'id': 'local_007',
        'name': 'Metoprolol',
        'generic_name': 'Metoprolol Tartrate',
        'manufacturer': 'Various Manufacturers',
        'substance': 'Metoprolol',
        'description':
            'Beta blocker used to treat high blood pressure and heart conditions',
        'purpose': 'Hypertension, Angina, Heart Failure',
      },
      {
        'id': 'local_008',
        'name': 'Sertraline',
        'generic_name': 'Sertraline Hydrochloride',
        'manufacturer': 'Various Manufacturers',
        'substance': 'Sertraline',
        'description':
            'SSRI antidepressant used to treat depression and anxiety disorders',
        'purpose': 'Depression, Anxiety Disorders',
      },
      {
        'id': 'local_009',
        'name': 'Simvastatin',
        'generic_name': 'Simvastatin',
        'manufacturer': 'Various Manufacturers',
        'substance': 'Simvastatin',
        'description': 'Statin medication used to lower lipid levels',
        'purpose': 'Hyperlipidemia',
      },
      {
        'id': 'local_010',
        'name': 'Amlodipine-Benazepril',
        'generic_name': 'Amlodipine Besylate and Benazepril Hydrochloride',
        'manufacturer': 'Various Manufacturers',
        'substance': 'Amlodipine, Benazepril',
        'description':
            'Combination medication used to treat high blood pressure',
        'purpose': 'Hypertension',
      },
    ];

    return commonDrugs
        .where((drug) =>
            drug['name'].toLowerCase().contains(query.toLowerCase()) ||
            drug['generic_name'].toLowerCase().contains(query.toLowerCase()) ||
            drug['substance'].toLowerCase().contains(query.toLowerCase()) ||
            drug['purpose'].toLowerCase().contains(query.toLowerCase()))
        .toList();
  }
}
