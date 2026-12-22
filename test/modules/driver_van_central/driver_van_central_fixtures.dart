import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_attendance.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/van_assistant.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/modules/driver_vans/data/dtos/driver_van_dto.dart';

import '../driver_documents/driver_documents_fixture.dart';

class TestShiftOccupancy implements ShiftOccupancy {
  const TestShiftOccupancy(this.shift, this.passengers);

  @override
  final OperationShift shift;

  @override
  final int passengers;
}

class TestDriverOccupancy implements DriverOccupancy {
  const TestDriverOccupancy({
    required this.shifts,
    required this.students,
    required this.studentsWithFamily,
  });

  @override
  final List<ShiftOccupancy> shifts;

  @override
  final int students;

  @override
  final int studentsWithFamily;
}

class TestDriverAttendance implements DriverAttendance {
  const TestDriverAttendance({
    required this.acceptingStudents,
    this.approved = true,
  });

  @override
  final bool acceptingStudents;

  @override
  final bool approved;
}

class TestVanAssistant implements VanAssistant {
  const TestVanAssistant({
    required this.token,
    required this.name,
    required this.status,
    this.email,
    this.activatedAt,
  });

  @override
  final String token;

  @override
  final String name;

  @override
  final VanAssistantStatus status;

  @override
  final String? email;

  @override
  final DateTime? activatedAt;
}

const testOccupancy = TestDriverOccupancy(
  shifts: [
    TestShiftOccupancy(OperationShift.morning, 16),
    TestShiftOccupancy(OperationShift.afternoon, 12),
    TestShiftOccupancy(OperationShift.night, 0),
  ],
  students: 28,
  studentsWithFamily: 24,
);

const testNightOccupancy = TestDriverOccupancy(
  shifts: [
    TestShiftOccupancy(OperationShift.morning, 3),
    TestShiftOccupancy(OperationShift.afternoon, 0),
    TestShiftOccupancy(OperationShift.night, 5),
  ],
  students: 8,
  studentsWithFamily: 8,
);

const testAttendance = TestDriverAttendance(acceptingStudents: true);

const closedAttendance = TestDriverAttendance(acceptingStudents: false);

const testAssistants = [
  TestVanAssistant(
    token: 'assistant-1',
    name: 'Marcos Lima',
    status: VanAssistantStatus.active,
  ),
  TestVanAssistant(
    token: 'assistant-2',
    name: 'Rita Souza',
    status: VanAssistantStatus.pending,
  ),
];

const firstVan = DriverVanDto(
  token: 'van-1',
  plate: 'SDF4E21',
  brand: 'Mercedes-Benz',
  model: 'Sprinter 415',
  manufactureYear: 2021,
  color: 'Branca',
  capacity: 16,
);

const secondVan = DriverVanDto(
  token: 'van-2',
  plate: 'RTA3B45',
  brand: 'Renault',
  model: 'Master',
  manufactureYear: 2019,
  color: 'Prata',
  capacity: 12,
  active: false,
);

final testVansCompliance = TestCompliance(
  vehicles: [
    TestVehicle(
      token: 'van-1',
      plate: 'SDF4E21',
      model: 'Sprinter 415',
      requirements: [
        approved(
          DocumentType.vehicleRegistration,
          expiresAt: DateTime(2026, 12, 2),
        ),
      ],
    ),
    TestVehicle(
      token: 'van-2',
      plate: 'RTA3B45',
      model: 'Master',
      requirements: [missing(DocumentType.vehicleRegistration)],
    ),
  ],
);
