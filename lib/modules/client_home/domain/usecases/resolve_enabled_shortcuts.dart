import 'package:vanep_mobile/modules/client_home/domain/value_objects/client_home.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/today_section.dart';

// Proposals and contracts open lists that have their own empty state; the
// other shortcuts act on the van of the day.
const alwaysEnabledShortcuts = {HomeShortcut.proposals, HomeShortcut.contracts};

class ResolveEnabledShortcuts {
  const ResolveEnabledShortcuts();

  Set<HomeShortcut> call(TodaySection today) {
    if (today.hasLinkedVan) return HomeShortcut.values.toSet();
    return alwaysEnabledShortcuts;
  }
}
