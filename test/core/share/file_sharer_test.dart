import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:vanep_mobile/core/share/file_sharer.dart';
import 'package:vanep_mobile/core/share/share_container.dart';
import 'package:vanep_mobile/core/share/text_sharer.dart';

void main() {
  test('registers the text and the file sharers', () {
    final getIt = GetIt.asNewInstance();
    registerShareDependencies(getIt);

    expect(getIt<TextSharer>(), isA<SharePlusTextSharer>());
    expect(getIt<FileSharer>(), isA<SharePlusFileSharer>());
  });
}
