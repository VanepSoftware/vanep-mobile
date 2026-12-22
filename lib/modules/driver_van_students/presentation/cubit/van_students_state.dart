import 'package:equatable/equatable.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/failures/driver_student_failure.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/van_student_filter.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/van_student_list.dart';

enum VanStudentsStatus { loading, loaded, loadFailed }

enum VanStudentsTab { all, pending }

sealed class VanStudentsNotice extends Equatable {
  const VanStudentsNotice();

  @override
  List<Object?> get props => const [];
}

final class VanStudentsMergedNotice extends VanStudentsNotice {
  const VanStudentsMergedNotice({required this.studentName});

  final String studentName;

  @override
  List<Object?> get props => [studentName];
}

final class VanStudentsDismissedNotice extends VanStudentsNotice {
  const VanStudentsDismissedNotice();
}

final class VanStudentsActionFailedNotice extends VanStudentsNotice {
  const VanStudentsActionFailedNotice({required this.failure});

  final DriverStudentFailure failure;

  @override
  List<Object?> get props => [failure];
}

class VanStudentsShareRequest extends Equatable {
  const VanStudentsShareRequest({required this.inviteUrl, this.studentName});

  final String inviteUrl;

  final String? studentName;

  @override
  List<Object?> get props => [inviteUrl, studentName];
}

class VanStudentsState extends Equatable {
  const VanStudentsState({
    this.status = VanStudentsStatus.loading,
    this.students = const [],
    this.tab = VanStudentsTab.all,
    this.filter = const VanStudentFilter(),
    this.query = '',
    this.isSearching = false,
    this.busyStudentToken,
    this.isSharingGroupLink = false,
    this.notice,
    this.shareRequest,
  });

  final VanStudentsStatus status;
  final List<DriverStudent> students;
  final VanStudentsTab tab;
  final VanStudentFilter filter;
  final String query;
  final bool isSearching;
  final String? busyStudentToken;
  final bool isSharingGroupLink;
  final VanStudentsNotice? notice;
  final VanStudentsShareRequest? shareRequest;

  List<DriverStudent> get pending => pendingStudents(students);

  List<DriverStudent> get visibleStudents => [
    for (final student in searchVanStudents(students, query))
      if (matchesStudentFilter(student, filter)) student,
  ];

  List<DriverStudent> get visiblePending => searchVanStudents(pending, query);

  bool isBusy(String studentToken) => busyStudentToken == studentToken;

  VanStudentsState copyWith({
    VanStudentsStatus? status,
    List<DriverStudent>? students,
    VanStudentsTab? tab,
    VanStudentFilter? filter,
    String? query,
    bool? isSearching,
    String? busyStudentToken,
    bool clearBusyStudent = false,
    bool? isSharingGroupLink,
    VanStudentsNotice? notice,
    bool clearNotice = false,
    VanStudentsShareRequest? shareRequest,
    bool clearShareRequest = false,
  }) {
    return VanStudentsState(
      status: status ?? this.status,
      students: students ?? this.students,
      tab: tab ?? this.tab,
      filter: filter ?? this.filter,
      query: query ?? this.query,
      isSearching: isSearching ?? this.isSearching,
      busyStudentToken: clearBusyStudent
          ? null
          : busyStudentToken ?? this.busyStudentToken,
      isSharingGroupLink: isSharingGroupLink ?? this.isSharingGroupLink,
      notice: clearNotice ? null : notice ?? this.notice,
      shareRequest: clearShareRequest
          ? null
          : shareRequest ?? this.shareRequest,
    );
  }

  @override
  List<Object?> get props => [
    status,
    students,
    tab,
    filter,
    query,
    isSearching,
    busyStudentToken,
    isSharingGroupLink,
    notice,
    shareRequest,
  ];
}
