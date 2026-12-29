import 'package:vanep_mobile/modules/negotiations/domain/value_objects/installment_preview.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

int? monthlyAmountOf(ProposalDraft draft) {
  final total = draft.totalAmountCents;
  final installments = draft.installments;
  if (total == null || installments == null) return null;
  return previewInstallmentAmount(total, installments);
}
