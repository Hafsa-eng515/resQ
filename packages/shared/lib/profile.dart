class UserRole {
  static const citizen = 'citizen';
  static const dispatcher = 'dispatcher';
  static const leader = 'leader';
  static const member = 'member';
}

class UserProfile {
  final String id;
  final String role;
  final String? fullName;
  final String? phone;

  const UserProfile({
    required this.id,
    required this.role,
    this.fullName,
    this.phone,
  });

  bool get isDispatcher => role == UserRole.dispatcher;
  bool get isCitizen => role == UserRole.citizen;
  bool get isLeader => role == UserRole.leader;
  bool get isMember => role == UserRole.member;

  String get roleLabel =>
      role.isEmpty ? role : role[0].toUpperCase() + role.substring(1);

  String get displayName =>
      (fullName != null && fullName!.trim().isNotEmpty) ? fullName!.trim() : roleLabel;

  String get initials {
    final parts = displayName.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(
        id: m['id'] as String,
        role: m['role'] as String,
        fullName: m['full_name'] as String?,
        phone: m['phone'] as String?,
      );
}