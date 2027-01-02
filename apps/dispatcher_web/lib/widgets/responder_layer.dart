import 'dart:async';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import '../theme.dart';
import 'team_dialogs.dart' show teamTypeColor, teamTypeIcon;

class ResponderLayer extends StatefulWidget {
  const ResponderLayer({super.key});

  @override
  State<ResponderLayer> createState() => _ResponderLayerState();
}

class _ResponderLayerState extends State<ResponderLayer> {
  List<ResponderPosition> _people = const [];
  bool _loading = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _load());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final people = await PositionService.fetch();
      if (mounted) setState(() => _people = people);
    } catch (_) {
      if (mounted) setState(() {});
    } finally {
      _loading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MarkerLayer(
      markers: [
        for (final p in _people)
          Marker(
            key: ValueKey(p.userId),
            point: LatLng(p.lat, p.lng),
            width: 34,
            height: 34,
            child: _dot(p),
          ),
      ],
    );
  }

  Widget _dot(ResponderPosition p) {
    final stale = ServerClock.now().difference(p.updatedAt.toLocal()).inSeconds > 60;
    final busy = p.dutyStatus == 'busy';
    return Tooltip(
      message: '${p.name}${p.isLeader ? ' (leader)' : ''}\n'
          '${p.teamName} · ${busy ? 'On assignment' : 'On duty'}\n'
          'Updated ${clockText(p.updatedAt)}',
      child: Opacity(
        opacity: stale ? 0.45 : 1,
        child: Container(
          decoration: BoxDecoration(
            color: teamTypeColor(p.teamType),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: busy
                  ? C.amber
                  : p.isLeader
                      ? C.text
                      : Colors.white,
              width: busy || p.isLeader ? 3 : 2,
            ),
          ),
          child: Icon(teamTypeIcon(p.teamType), size: 18, color: Colors.white),
        ),
      ),
    );
  }
}