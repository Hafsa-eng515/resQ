import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'theme.dart';

enum AppPage { live, queue, incident, teams, reports }

class PageNotifier extends Notifier<AppPage> {
  @override
  AppPage build() => AppPage.live;
  void go(AppPage p) => state = p;
}

final pageProvider = NotifierProvider<PageNotifier, AppPage>(PageNotifier.new);

class SelectedIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? id) => state = id;
}

final selectedIdProvider =
    NotifierProvider<SelectedIdNotifier, String?>(SelectedIdNotifier.new);

/// Active emergencies: needs-attention first, then by priority, then longest waiting.
List<Emergency> activeSorted(List<Emergency> all) {
  final list = all.where((e) => isActive(e.status)).toList();
  list.sort((a, b) {
    final r1 = attentionRank(a.status).compareTo(attentionRank(b.status));
    if (r1 != 0) return r1;
    final r2 = priorityRank(a.priority).compareTo(priorityRank(b.priority));
    if (r2 != 0) return r2;
    return a.createdAt.compareTo(b.createdAt);
  });
  return list;
}

void openIncident(WidgetRef ref, String id) {
  ref.read(selectedIdProvider.notifier).select(id);
  ref.read(pageProvider.notifier).go(AppPage.incident);
}
