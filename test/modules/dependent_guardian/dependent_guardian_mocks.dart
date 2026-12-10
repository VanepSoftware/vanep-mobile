import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/share/text_sharer.dart';
import 'package:vanep_mobile/modules/dependent_guardian/data/datasources/dependent_guardian_remote_datasource.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/repositories/dependent_guardian_repository.dart';

class MockDio extends Mock implements Dio {}

class MockGuardianRemote extends Mock
    implements DependentGuardianRemoteDataSource {}

class MockGuardianRepository extends Mock
    implements DependentGuardianRepository {}

class MockTextSharer extends Mock implements TextSharer {}
