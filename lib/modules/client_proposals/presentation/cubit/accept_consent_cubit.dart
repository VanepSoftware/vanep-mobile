import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/negotiations/domain/value_objects/child_data_consent.dart';

class AcceptConsentCubit extends Cubit<bool> {
  AcceptConsentCubit() : super(false);

  ChildDataConsent? get consent =>
      state ? const ChildDataConsent.granted() : null;

  void changeChecked(bool isChecked) => emit(isChecked);
}
