class Emergency {
  final String id;
  final String type;
  final String status;
  final String priority;
  final String? description;
  final String? address;
  final double lat;
  final double lng;
  final DateTime createdAt;
  final int? caseNo;

  Emergency({
    required this.id,
    required this.type,
    required this.status,
    this.priority = 'medium',
    this.description,
    this.address,
    required this.lat,
    required this.lng,
    required this.createdAt,
    this.caseNo,
  });

  
  String get code =>
      caseNo == null ? '#${id.substring(0, 4).toUpperCase()}' : 'RQ-$caseNo';

  
  String get place => (address != null && address!.trim().isNotEmpty)
      ? address!
      : '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';

  factory Emergency.fromMap(Map<String, dynamic> m) => Emergency(
        id: m['id'] as String,
        type: m['type'] as String,
        status: m['status'] as String,
        priority: (m['priority'] as String?) ?? 'medium',
        description: m['description'] as String?,
        address: m['address'] as String?,
        lat: (m['lat'] as num).toDouble(),
        lng: (m['lng'] as num).toDouble(),
        createdAt: DateTime.parse(m['created_at'] as String),
        caseNo: m['case_no'] as int?,
      );

  /// Citizen app uses this when inserting a new SOS
  static Map<String, dynamic> newInsert({
    required String type,
    required double lat,
    required double lng,
    String? description,
    String? address,
  }) =>
      {
        'type': type,
        'description': description,
        'address': address,
        'location': 'SRID=4326;POINT($lng $lat)', 
      };
}