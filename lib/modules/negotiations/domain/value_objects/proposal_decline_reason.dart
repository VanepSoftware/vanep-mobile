import 'package:vanep_mobile/core/domain/schedule/api_name.dart';

// Why the family declined a proposal, in the order of the decline sheet.
enum ProposalDeclineReason {
  priceTooHigh('PRICE_TOO_HIGH'),
  scheduleMismatch('SCHEDULE_MISMATCH'),
  choseAnotherDriver('CHOSE_ANOTHER_DRIVER'),
  noLongerNeeded('NO_LONGER_NEEDED'),
  other('OTHER');

  const ProposalDeclineReason(this.apiName);

  final String apiName;

  static ProposalDeclineReason? fromApi(Object? raw) {
    return findByApiName(values, (value) => value.apiName, raw);
  }

  static String? toApi(ProposalDeclineReason? value) => value?.apiName;
}
