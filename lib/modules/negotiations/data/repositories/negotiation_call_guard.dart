import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/network/api_problem.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

enum _NegotiationErrorKind { notFound, conflict, rejected, invalid }

const Map<String, _NegotiationErrorKind> _kindsByCode = {
  // Not found
  ApiErrorCodes.serviceRequestNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.serviceRequestDependentNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.serviceRequestDriverNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.proposalNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.contractNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.clientDriverNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.clientDriverClientNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.clientDriverDriverNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.dependentNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.clientNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.clientProfileNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.driverNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.userDriverProfileNotFound: _NegotiationErrorKind.notFound,
  ApiErrorCodes.requestRouteNotFound: _NegotiationErrorKind.notFound,

  // Conflicts
  ApiErrorCodes.serviceRequestOpenExists: _NegotiationErrorKind.conflict,
  ApiErrorCodes.serviceRequestLinkHasContract: _NegotiationErrorKind.conflict,
  ApiErrorCodes.serviceRequestNotOpen: _NegotiationErrorKind.conflict,
  ApiErrorCodes.serviceRequestNotReady: _NegotiationErrorKind.conflict,
  ApiErrorCodes.proposalSentConflict: _NegotiationErrorKind.conflict,
  ApiErrorCodes.proposalAcceptStale: _NegotiationErrorKind.conflict,
  ApiErrorCodes.proposalAcceptSlotTaken: _NegotiationErrorKind.conflict,
  ApiErrorCodes.proposalNotCurrent: _NegotiationErrorKind.conflict,
  ApiErrorCodes.proposalAdjustmentNonePending: _NegotiationErrorKind.conflict,
  ApiErrorCodes.proposalRequestNotOpen: _NegotiationErrorKind.conflict,
  ApiErrorCodes.contractActiveConflict: _NegotiationErrorKind.conflict,
  ApiErrorCodes.contractStatusInvalidTransition: _NegotiationErrorKind.conflict,
  ApiErrorCodes.clientDriverAlreadyBlocked: _NegotiationErrorKind.conflict,
  ApiErrorCodes.clientDriverDuplicatePair: _NegotiationErrorKind.conflict,
  ApiErrorCodes.clientDriverNotBlocked: _NegotiationErrorKind.conflict,
  ApiErrorCodes.requestConflict: _NegotiationErrorKind.conflict,

  // Business rejections
  // The driver solves a removed van by choosing another one in the composer.
  ApiErrorCodes.proposalVehicleNotFound: _NegotiationErrorKind.rejected,
  ApiErrorCodes.serviceRequestOpenLimit: _NegotiationErrorKind.rejected,
  ApiErrorCodes.serviceRequestLinkBlocked: _NegotiationErrorKind.rejected,
  ApiErrorCodes.serviceRequestItemSlotTaken: _NegotiationErrorKind.rejected,
  ApiErrorCodes.serviceRequestDriverNotAvailable:
      _NegotiationErrorKind.rejected,
  ApiErrorCodes.proposalExpired: _NegotiationErrorKind.rejected,
  ApiErrorCodes.proposalItemDependentUnavailable:
      _NegotiationErrorKind.rejected,
  ApiErrorCodes.proposalItemsMismatch: _NegotiationErrorKind.rejected,
  ApiErrorCodes.proposalSlotsNotRequested: _NegotiationErrorKind.rejected,
  ApiErrorCodes.proposalPeriodInvalid: _NegotiationErrorKind.rejected,
  ApiErrorCodes.proposalPeriodTooLong: _NegotiationErrorKind.rejected,
  ApiErrorCodes.proposalInstallmentsBelowOneCent:
      _NegotiationErrorKind.rejected,
  ApiErrorCodes.proposalAdjustmentEmpty: _NegotiationErrorKind.rejected,
  ApiErrorCodes.proposalDriverAddressRequired: _NegotiationErrorKind.rejected,
  ApiErrorCodes.proposalCredentialsInvalid: _NegotiationErrorKind.rejected,
  ApiErrorCodes.contractLinkBlocked: _NegotiationErrorKind.rejected,
  ApiErrorCodes.contractDriverNotApproved: _NegotiationErrorKind.rejected,
  ApiErrorCodes.contractPeriodInvalid: _NegotiationErrorKind.rejected,
  ApiErrorCodes.contractPeriodTooLong: _NegotiationErrorKind.rejected,
  ApiErrorCodes.contractInstallmentsBelowOneCent:
      _NegotiationErrorKind.rejected,
  ApiErrorCodes.contractItemAddressRequired: _NegotiationErrorKind.rejected,
  ApiErrorCodes.contractItemDependentNotInLink: _NegotiationErrorKind.rejected,
  ApiErrorCodes.contractItemDuplicateDependent: _NegotiationErrorKind.rejected,
  ApiErrorCodes.contractItemSchoolRequired: _NegotiationErrorKind.rejected,
  ApiErrorCodes.contractItemSlotConflict: _NegotiationErrorKind.rejected,
  ApiErrorCodes.contractStatusRequiresSuccessor: _NegotiationErrorKind.rejected,
  ApiErrorCodes.driverNotApproved: _NegotiationErrorKind.rejected,
  ApiErrorCodes.clientDriverDriverNotApproved: _NegotiationErrorKind.rejected,
  ApiErrorCodes.clientDriverBlockHasContract: _NegotiationErrorKind.rejected,
  ApiErrorCodes.clientDriverUnblockNotBlocker: _NegotiationErrorKind.rejected,
  ApiErrorCodes.requestUnprocessable: _NegotiationErrorKind.rejected,

  // Validation / invalid payload
  ApiErrorCodes.validationFailed: _NegotiationErrorKind.invalid,
  ApiErrorCodes.requestBodyUnreadable: _NegotiationErrorKind.invalid,
  ApiErrorCodes.requestParameterInvalid: _NegotiationErrorKind.invalid,
  ApiErrorCodes.serviceRequestDayLegRequired: _NegotiationErrorKind.invalid,
  ApiErrorCodes.serviceRequestDayNoSchool: _NegotiationErrorKind.invalid,
  ApiErrorCodes.serviceRequestDayWeekdayDuplicate:
      _NegotiationErrorKind.invalid,
  ApiErrorCodes.serviceRequestItemDependentDuplicate:
      _NegotiationErrorKind.invalid,
  ApiErrorCodes.contractStatusRequired: _NegotiationErrorKind.invalid,
  ApiErrorCodes.proposalAcceptConsentRequired: _NegotiationErrorKind.invalid,
};

NegotiationFailure negotiationFailureFrom(DioException exception) {
  final problem = ApiProblem.fromDioException(exception);
  if (problem.isNetworkFailure) return const NegotiationNetworkFailure();

  final code = problem.code;
  final kind = code != null ? _kindsByCode[code] : null;
  return switch (kind) {
    _NegotiationErrorKind.notFound => const NegotiationNotFoundFailure(),
    _NegotiationErrorKind.conflict => NegotiationConflictFailure(
      detail: problem.detailText,
      code: code!,
    ),
    _NegotiationErrorKind.rejected => NegotiationRejectedFailure(
      detail: problem.detailText,
      code: code!,
      failedCredentials: readFailedCredentials(exception.response?.data),
    ),
    _NegotiationErrorKind.invalid => NegotiationInvalidFailure(code: code!),
    null => const NegotiationUnexpectedFailure(),
  };
}

List<DocumentType> readFailedCredentials(Object? body) {
  final raw = body is Map ? body['failedCredentials'] : null;
  final entries = raw is List ? raw : const <Object?>[];
  return [for (final entry in entries) ?DocumentType.fromRequirementApi(entry)];
}

Future<Result<NegotiationFailure, T>> guardNegotiationCall<T>(
  Future<T> Function() call,
) async {
  try {
    return Ok(await call());
  } on DioException catch (exception) {
    return Err(negotiationFailureFrom(exception));
  } on FormatException {
    return const Err(NegotiationUnexpectedFailure());
  }
}
