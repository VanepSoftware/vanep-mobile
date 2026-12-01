import 'package:share_plus/share_plus.dart';

abstract class FileSharer {
  Future<void> sharePdf(String path, {required String fileName});
}

class SharePlusFileSharer implements FileSharer {
  const SharePlusFileSharer();

  @override
  Future<void> sharePdf(String path, {required String fileName}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, name: fileName, mimeType: 'application/pdf')],
      ),
    );
  }
}
