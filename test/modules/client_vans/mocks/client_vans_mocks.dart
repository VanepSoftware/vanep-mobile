import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/phone/phone_caller.dart';
import 'package:vanep_mobile/modules/client_home/domain/usecases/find_driver_rating_availability.dart';
import 'package:vanep_mobile/modules/client_vans/domain/repositories/client_vans_repository.dart';
import 'package:vanep_mobile/modules/client_vans/domain/usecases/find_contract_credentials.dart';
import 'package:vanep_mobile/modules/client_vans/domain/usecases/find_my_client_vans.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';

class MockClientVansRepository extends Mock implements ClientVansRepository {}

class MockFindMyClientVans extends Mock implements FindMyClientVans {}

class MockFindContractCredentials extends Mock
    implements FindContractCredentials {}

class MockFindDriverRatingAvailability extends Mock
    implements FindDriverRatingAvailability {}

class MockPhoneCaller extends Mock implements PhoneCaller {}

class MockClientVansCubit extends MockCubit<ClientVansState>
    implements ClientVansCubit {}
