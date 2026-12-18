class EmergencyType {
  static const fire = 'fire';
  static const accident = 'accident';
  static const flood = 'flood';
  static const medical = 'medical';
  static const all = [fire, accident, flood, medical];
}

class EmergencyStatus {
  static const newReport = 'new';
  static const assigned = 'assigned';
  static const accepted = 'accepted';
  static const onTheWay = 'on_the_way';
  static const arrived = 'arrived';
  static const resolved = 'resolved';
  static const cancelled = 'cancelled';
}

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');