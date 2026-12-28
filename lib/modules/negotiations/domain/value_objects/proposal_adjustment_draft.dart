import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/negotiations/domain/value_objects/draft_text.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';

const adjustmentNoteMaxLength = 500;

enum ProposalAdjustmentDraftError {
  fieldRequired,
  suggestionRequired,
  noteRequired,
  noteTooLong,
}

class ProposalAdjustmentDraft extends Equatable {
  const ProposalAdjustmentDraft({this.field, this.suggestion, this.note = ''});

  final ProposalAdjustmentField? field;

  final ProposalAdjustmentSuggestion? suggestion;

  final String note;

  String? get noteToSend => trimmedOrNull(note);

  ProposalAdjustmentDraft withField(ProposalAdjustmentField value) {
    if (value == field) return this;
    return ProposalAdjustmentDraft(field: value, note: note);
  }

  ProposalAdjustmentDraft withSuggestion(ProposalAdjustmentSuggestion? value) {
    return ProposalAdjustmentDraft(field: field, suggestion: value, note: note);
  }

  ProposalAdjustmentDraft withNote(String value) {
    return ProposalAdjustmentDraft(
      field: field,
      suggestion: suggestion,
      note: value,
    );
  }

  @override
  List<Object?> get props => [field, suggestion, note];
}

Set<ProposalAdjustmentDraftError> validateProposalAdjustmentDraft(
  ProposalAdjustmentDraft draft,
) {
  final field = draft.field;
  return {
    if (field == null)
      ProposalAdjustmentDraftError.fieldRequired
    else if (field != adjustmentFieldOf(draft.suggestion))
      ProposalAdjustmentDraftError.suggestionRequired,
    if (field == ProposalAdjustmentField.other && draft.noteToSend == null)
      ProposalAdjustmentDraftError.noteRequired,
    if (isLongerThan(draft.note, adjustmentNoteMaxLength))
      ProposalAdjustmentDraftError.noteTooLong,
  };
}
