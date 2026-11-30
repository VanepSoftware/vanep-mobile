import 'package:get_it/get_it.dart';

import 'package:vanep_mobile/core/legal/legal_page_opener.dart';

void registerLegalDependencies(GetIt getIt) {
  getIt.registerLazySingleton<LegalPageOpener>(
    () => const UrlLauncherLegalPageOpener(),
  );
}
