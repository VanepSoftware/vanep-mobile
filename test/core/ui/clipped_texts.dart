import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

// Text cut by a fixed height throws no overflow error, so it is measured here.
List<String> findClippedTexts(WidgetTester tester) => [
  for (final paragraph in tester.allRenderObjects.whereType<RenderParagraph>())
    if (paragraph.getMaxIntrinsicHeight(paragraph.size.width) >
        paragraph.size.height + 0.5)
      paragraph.text.toPlainText(),
];
