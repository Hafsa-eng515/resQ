class TeamType {
  static const fire = 'fire';
  static const medical = 'medical';
  static const rescue = 'rescue';
  static const police = 'police';
  static const all = [fire, medical, rescue, police];
}

class DutyStatus {
  static const onDuty = 'on_duty';
  static const offDuty = 'off_duty';
  static const busy = 'busy';
}

enum TeamAvailability { available, onAssignment, offline }

String? _hhmm(dynamic t) {
  if (t is! String || t.length < 5) return null;
  return t.substring(0, 5);
}

class TeamMember {
  final String userId;
  final String name;
  final String? phone;
  final bool isLeader;
  final String? designation;
  final String dutyStatus;
  final double? lat;
  final double? lng;
  final DateTime? locationUpdatedAt;

  const TeamMember({
    required this.userId,
    required this.name,
    this.phone,
    required this.isLeader,
    this.designation,
    required this.dutyStatus,
    this.lat,
    this.lng,
    this.locationUpdatedAt,
  });

  bool get isOnDuty => dutyStatus == DutyStatus.onDuty;
  bool get isBusy => dutyStatus == DutyStatus.busy;

  String get roleLabel {
    if (isLeader) return 'Team lead';
    final d = designation?.trim();
    return (d == null || d.isEmpty) ? 'Responder' : d;
  }

  factory TeamMember.fromMap(Map<String, dynamic> m) {
    final profile = m['profiles'] as Map<String, dynamic>?;
    final rawName = (profile?['full_name'] as String?)?.trim();
    final ts = m['location_updated_at'] as String?;
    return TeamMember(
      userId: m['user_id'] as String,
      name: (rawName == null || rawName.isEmpty) ? 'Unnamed responder' : rawName,
      phone: profile?['phone'] as String?,
      isLeader: m['is_leader'] as bool,
      designation: m['designation'] as String?,
      dutyStatus: m['duty_status'] as String,
      lat: (m['current_lat'] as num?)?.toDouble(),
      lng: (m['current_lng'] as num?)?.toDouble(),
      locationUpdatedAt: ts == null ? null : DateTime.parse(ts),
    );
  }
}

class Team {
  final String id;
  final String name;
  final String type;
  final String? station;
  final String? shiftStart;
  final String? shiftEnd;
  final double baseLat;
  final double baseLng;
  final List<TeamMember> members;

  const Team({
    required this.id,
    required this.name,
    required this.type,
    this.station,
    this.shiftStart,
    this.shiftEnd,
    required this.baseLat,
    required this.baseLng,
    required this.members,
  });

  TeamMember? get leader {
    for (final m in members) {
      if (m.isLeader) return m;
    }
    return null;
  }

  /// Members (not the leader) who are on duty and free.
  int get freeMembers => members.where((m) => !m.isLeader && m.isOnDuty).length;
  int get busyMembers => members.where((m) => m.isBusy).length;
  int get onDutyCount => members.where((m) => m.isOnDuty).length;

  /// Same rule the server uses: leader on duty and at least one free member.
  bool get isReady => (leader?.isOnDuty ?? false) && freeMembers > 0;

  TeamAvailability get availability {
    if (members.any((m) => m.isBusy)) return TeamAvailability.onAssignment;
    if (isReady) return TeamAvailability.available;
    return TeamAvailability.offline;
  }

  String? get shiftText =>
      (shiftStart == null || shiftEnd == null) ? null : '$shiftStart–$shiftEnd PKT';

  factory Team.fromMap(Map<String, dynamic> m) {
    final rows = (m['team_members'] as List<dynamic>? ?? [])
        .map((r) => TeamMember.fromMap(r as Map<String, dynamic>))
        .toList()
      ..sort((a, b) {
        if (a.isLeader != b.isLeader) return a.isLeader ? -1 : 1;
        return a.name.compareTo(b.name);
      });
    return Team(
      id: m['id'] as String,
      name: m['name'] as String,
      type: m['type'] as String,
      station: m['station'] as String?,
      shiftStart: _hhmm(m['shift_start']),
      shiftEnd: _hhmm(m['shift_end']),
      baseLat: (m['base_lat'] as num).toDouble(),
      baseLng: (m['base_lng'] as num).toDouble(),
      members: rows,
    );
  }
}