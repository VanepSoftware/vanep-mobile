import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/student_detail_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_students_view.dart';

import '../contract_page_fixtures.dart';
import '../contracts_fixtures.dart';

void main() {
  List<ContractStudentView> studentsOf(
    List<TestContractItem> items, {
    ContractViewer viewer = ContractViewer.client,
    int? waitMinutes,
  }) {
    return contractStudentsViewOf(
      ptL10n,
      TestContract(
        clientName: 'Maria Oliveira',
        driverName: 'João Pedro Lima',
        driverWaitToleranceMinutes: waitMinutes,
        items: items,
      ),
      viewer,
    );
  }

  final pedro = TestContractItem(
    dependentName: 'Pedro Oliveira',
    dependentAge: 8,
    schoolName: 'Colégio Delta',
    pickupStreet: 'QNL 5, Conj. F',
    pickupNumber: 'casa 12',
    pickupNeighborhood: 'Taguatinga',
    pickupCityName: 'Brasília',
    slots: testSlots(),
  );

  test('the client opens the student of the contract with the driver', () {
    final student = studentsOf([pedro]).single;

    expect(student.name, 'Pedro Oliveira');
    expect(student.ageLabel, isNull);
    expect(student.detailTitle, 'Pedro');
    expect(student.detailCaption, 'Contrato com João Pedro Lima');
    expect(student.detail.ageLabel, isNull);
  });

  test('the driver, who does not know the student, sees the age', () {
    final student = studentsOf([pedro], viewer: ContractViewer.driver).single;

    expect(student.ageLabel, '8 anos');
    expect(student.detailCaption, 'Contrato com Maria Oliveira');
    expect(student.detail.ageLabel, '8 anos');
  });

  test('the detail has the school, the full pickup, the wait and the days', () {
    final detail = studentsOf([pedro], waitMinutes: 10).single.detail;

    expect(detail.school, const VanepStudentPlace(title: 'Colégio Delta'));
    expect(
      detail.pickup,
      const VanepStudentPlace(
        title: 'QNL 5, Conj. F, casa 12',
        details: 'Taguatinga · Brasília',
      ),
    );
    expect(detail.pickupRows, waitAtStopRows(ptL10n, 10));
    expect([
      for (final day in detail.days) day.weekday,
    ], weekdaysMondayToFriday);
  });

  test('a pickup without the street is named by its area or omitted', () {
    VanepStudentPlace? pickupOf({String? neighborhood, String city = ''}) =>
        studentsOf([
          TestContractItem(
            pickupStreet: '',
            pickupNumber: null,
            pickupNeighborhood: neighborhood,
            pickupCityName: city,
          ),
        ]).single.detail.pickup;

    expect(
      pickupOf(neighborhood: 'Taguatinga', city: 'Brasília'),
      const VanepStudentPlace(title: 'Taguatinga · Brasília'),
    );
    expect(pickupOf(), isNull);
  });

  test('each student is a view of its own', () {
    final students = studentsOf([
      pedro,
      const TestContractItem(dependentName: 'Ana Oliveira'),
    ]);

    expect(
      [for (final student in students) student.name],
      ['Pedro Oliveira', 'Ana Oliveira'],
    );
  });
}
