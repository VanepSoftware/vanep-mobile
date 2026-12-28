import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/formatters/postal_address_display.dart';
import 'package:vanep_mobile/core/formatters/student_detail_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';

class ContractStudentView extends Equatable {
  const ContractStudentView({
    required this.dependentToken,
    required this.name,
    required this.detailTitle,
    required this.detailCaption,
    required this.detail,
    this.ageLabel,
  });

  final String dependentToken;

  final String name;

  final String? ageLabel;

  final String detailTitle;

  final String detailCaption;

  final VanepStudentDetailContent detail;

  @override
  List<Object?> get props => [
    dependentToken,
    name,
    ageLabel,
    detailTitle,
    detailCaption,
    detail,
  ];
}

// The age goes to both parties, but only the driver, who does not know the
// student, sees it.
List<ContractStudentView> contractStudentsViewOf(
  AppLocalizations l10n,
  Contract contract,
  ContractViewer viewer,
) {
  final isDriver = viewer == ContractViewer.driver;
  final counterpart = isDriver
      ? contract.clientName
      : contract.driverDisplayName;
  return [
    for (final item in contract.items)
      ContractStudentView(
        dependentToken: item.dependentToken,
        name: item.dependentName,
        ageLabel: isDriver ? studentAgeLabel(l10n, item.dependentAge) : null,
        detailTitle: firstNameOf(item.dependentName),
        detailCaption: l10n.studentDetailContractWith(counterpart),
        detail: contractStudentContent(
          l10n,
          contract,
          item,
          isDriver: isDriver,
        ),
      ),
  ];
}

VanepStudentDetailContent contractStudentContent(
  AppLocalizations l10n,
  Contract contract,
  ContractItem item, {
  required bool isDriver,
}) {
  return VanepStudentDetailContent(
    name: item.dependentName,
    seed: item.dependentToken,
    ageLabel: isDriver ? studentAgeLabel(l10n, item.dependentAge) : null,
    school: schoolPlaceOf(item.schoolName, item.schoolAddress),
    pickup: contractPickupPlace(item),
    pickupRows: waitAtStopRows(l10n, contract.driverWaitToleranceMinutes),
    days: studentDaysOfSlots(l10n, item.slots),
  );
}

// An admin contract may come without the street; the area then names the stop.
VanepStudentPlace? contractPickupPlace(ContractItem item) {
  final street = contractStreetLine(item);
  final place = contractPlaceLine(item);
  if (street.trim().isNotEmpty) {
    return VanepStudentPlace(title: street, details: place);
  }
  return place.isEmpty ? null : VanepStudentPlace(title: place);
}

String contractStreetLine(ContractItem item) {
  return joinPostalStreetLine(
    street: item.pickupStreet,
    number: item.pickupNumber,
    complement: item.pickupComplement,
  );
}

String contractPlaceLine(ContractItem item) {
  return [
    ?item.pickupNeighborhood,
    cityAndUf(item.pickupCityName, item.pickupStateUf),
  ].where((part) => part.trim().isNotEmpty).join(' · ');
}
