import 'package:vanep_mobile/core/formatters/student_detail_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_students_view.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/unlinked_passenger.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_student_detail_state.dart';

VanepStudentDetailContent vanStudentDetailContent(
  AppLocalizations l10n,
  VanStudentDetail detail,
) {
  return switch (detail) {
    ContractStudentDetail(:final contract, :final item) =>
      contractStudentContent(l10n, contract, item, isDriver: true),
    UnlinkedStudentDetail(:final passenger) => unlinkedStudentContent(
      l10n,
      passenger,
    ),
  };
}

VanepStudentDetailContent unlinkedStudentContent(
  AppLocalizations l10n,
  UnlinkedPassenger passenger,
) {
  final address = passenger.address;
  return VanepStudentDetailContent(
    name: passenger.name,
    seed: passenger.token,
    school: schoolPlaceOf(passenger.schoolName, passenger.schoolAddress),
    pickup: address == null ? null : fullPickupPlaceOf(address),
    days: studentDaysOfSlots(l10n, passenger.slots),
  );
}
