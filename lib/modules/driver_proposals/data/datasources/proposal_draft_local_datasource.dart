import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:vanep_mobile/modules/driver_proposals/data/dtos/proposal_conditions_dto.dart';
import 'package:vanep_mobile/modules/driver_proposals/data/dtos/proposal_draft_dto.dart';

class ProposalDraftLocalDataSource {
  const ProposalDraftLocalDataSource(this.preferences);

  final SharedPreferencesAsync preferences;

  static const conditionsKey = 'driver_proposals.default_conditions';

  static String draftKeyOf(String requestToken) =>
      'driver_proposals.draft.$requestToken';

  Future<ProposalDraftDto?> readDraft(String requestToken) =>
      readJson(draftKeyOf(requestToken), ProposalDraftDto.fromJson);

  Future<void> writeDraft(String requestToken, ProposalDraftDto draft) {
    return preferences.setString(
      draftKeyOf(requestToken),
      jsonEncode(draft.toJson()),
    );
  }

  Future<void> removeDraft(String requestToken) =>
      preferences.remove(draftKeyOf(requestToken));

  Future<ProposalConditionsDto?> readConditions() =>
      readJson(conditionsKey, ProposalConditionsDto.fromJson);

  Future<void> writeConditions(ProposalConditionsDto conditions) {
    return preferences.setString(
      conditionsKey,
      jsonEncode(conditions.toJson()),
    );
  }

  Future<void> removeConditions() => preferences.remove(conditionsKey);

  Future<T?> readJson<T>(
    String key,
    T Function(Map<String, Object?> json) fromJson,
  ) async {
    final raw = await preferences.getString(key);
    if (raw == null) return null;
    return fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
  }
}
