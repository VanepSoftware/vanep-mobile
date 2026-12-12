import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_clause_key.dart';

abstract class ContractSummary {
  String get driverName;

  ContractSummaryVehicle? get vehicle;

  List<ContractSummaryItem> get items;

  DateTime get startsOn;

  DateTime get endsOn;

  int get totalAmountCents;

  int get installments;

  int get installmentAmountCents;

  int get lastInstallmentAmountCents;

  int get dueDay;

  int? get enrollmentFeeCents;

  List<ContractClause> get clauses;
}

abstract class ContractSummaryVehicle {
  String get plate;

  String get model;
}

abstract class ContractSummaryItem {
  String get dependentName;

  String get schoolName;

  List<Weekday> get weekdays;
}

abstract class ContractClause {
  ContractClauseKey get key;

  String get title;

  String get text;
}
