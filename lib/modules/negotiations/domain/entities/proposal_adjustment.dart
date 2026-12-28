import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';

abstract class ProposalAdjustment {
  ProposalAdjustmentSuggestion? get suggestion;

  String? get note;

  DateTime get createdAt;

  /// When the driver kept the version as it is.
  DateTime? get answeredAt;
}

extension ProposalAdjustmentSubject on ProposalAdjustment {
  ProposalAdjustmentField get field => adjustmentFieldOf(suggestion);
}
