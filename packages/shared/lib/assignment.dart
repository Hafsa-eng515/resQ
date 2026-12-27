class AssignmentStatus {
  static const offered = 'offered';
  static const accepted = 'accepted';
  static const rejected = 'rejected';
  static const expired = 'expired';
  static const cancelled = 'cancelled';
  static const completed = 'completed';
}

class Assignment {
  final String id;
  final String emergencyId;
  final String teamId;
  final String teamName;
  final String? teamType;
  final String? station;
  final String status;
  final String assignedBy; 
  final DateTime offeredAt;
  final DateTime? expiresAt;
  final DateTime? respondedAt;
  final String? rejectReason;
  final String? note;

  const Assignment({
    required this.id,
    required this.emergencyId,
    required this.teamId,
    required this.teamName,
    this.teamType,
    this.station,
    required this.status,
    required this.assignedBy,
    required this.offeredAt,
    this.expiresAt,
    this.respondedAt,
    this.rejectReason,
    this.note,
  });

  bool get isOffered => status == AssignmentStatus.offered;
  bool get isActive => status == AssignmentStatus.offered || status == AssignmentStatus.accepted;
  bool get isManual => assignedBy == 'dispatcher';

  factory Assignment.fromMap(Map<String, dynamic> m) {
    final team = m['teams'] as Map<String, dynamic>?;
    DateTime? ts(dynamic v) => v == null ? null : DateTime.parse(v as String);
    return Assignment(
      id: m['id'] as String,
      emergencyId: m['emergency_id'] as String,
      teamId: m['team_id'] as String,
      teamName: (team?['name'] as String?) ?? 'Unknown team',
      teamType: team?['type'] as String?,
      station: team?['station'] as String?,
      status: m['status'] as String,
      assignedBy: m['assigned_by'] as String,
      offeredAt: DateTime.parse(m['offered_at'] as String),
      expiresAt: ts(m['expires_at']),
      respondedAt: ts(m['responded_at']),
      rejectReason: m['reject_reason'] as String?,
      note: m['note'] as String?,
    );
  }
}