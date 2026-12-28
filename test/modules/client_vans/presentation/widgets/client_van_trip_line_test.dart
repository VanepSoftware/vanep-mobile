import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/formatters/client_vans_labels.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_trip_line.dart';

import '../../support/client_vans_harness.dart';

void main() {
  Future<void> pumpLine(
    WidgetTester tester, {
    RouteLeg leg = RouteLeg.outbound,
    List<double> stops = const [],
    List<({double at, String text})> labels = const [(at: 1, text: 'Ana')],
    double edgeRoom = 1,
  }) {
    return tester.pumpWidget(
      clientVansApp(
        Scaffold(
          body: SizedBox(
            width: 280,
            child: ClientVanTripLine(
              leg: leg,
              marks: (stops: stops, labels: labels, edgeRoom: edgeRoom),
              tone: TripLineTone.onBrand,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('the ends of the line are the house and the school', (
    tester,
  ) async {
    double centerOf(IconData icon) => tester.getCenter(find.byIcon(icon)).dx;

    await pumpLine(tester);
    expect(
      centerOf(Icons.home_rounded),
      lessThan(centerOf(Icons.school_rounded)),
    );

    await pumpLine(tester, leg: RouteLeg.homebound);
    expect(
      centerOf(Icons.school_rounded),
      lessThan(centerOf(Icons.home_rounded)),
    );
  });

  testWidgets('long labels are cut instead of covering each other', (
    tester,
  ) async {
    const names = ['Maximiliano', 'Guilhermina', 'Wellington'];
    await pumpLine(
      tester,
      leg: RouteLeg.homebound,
      stops: const [0.36, 0.7],
      labels: const [
        (at: 0, text: 'Maximiliano'),
        (at: 0.36, text: 'Guilhermina'),
        (at: 0.7, text: 'Wellington'),
      ],
    );

    final rects = [for (final name in names) tester.getRect(find.text(name))];
    expect(rects[0].right, lessThanOrEqualTo(rects[1].left));
    expect(rects[1].right, lessThanOrEqualTo(rects[2].left));
    expect(rects[2].right, lessThanOrEqualTo(280));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long school name is cut and a short one is not', (
    tester,
  ) async {
    Future<bool> isCut(String school) async {
      await pumpLine(
        tester,
        labels: [(at: 1, text: school)],
        edgeRoom: schoolNameRoom,
      );
      final label = find.text(school);
      expect(tester.getRect(label).right, 280);
      expect(
        tester.getSize(label).width,
        moreOrLessEquals(280 * schoolNameRoom),
      );
      return tester
          .renderObject<RenderParagraph>(
            find.descendant(of: label, matching: find.byType(RichText)),
          )
          .didExceedMaxLines;
    }

    expect(await isCut('Colégio Objetivo DF - Taguatinga Norte'), isTrue);
    expect(await isCut('Escola Sol'), isFalse);
  });

  test('a label at an end of the line keeps to its room', () {
    expect(tripLabelSpan(const [0], 0, edgeRoom: 0.4), (start: 0.0, end: 0.4));
    expect(tripLabelSpan(const [1], 0, edgeRoom: 0.4), (start: 0.6, end: 1.0));
    expect(tripLabelSpan(const [1], 0, edgeRoom: 1), (start: 0.0, end: 1.0));
  });

  test('a label between two others is centered on its stop', () {
    final span = tripLabelSpan(const [0, 0.5, 1], 1, edgeRoom: 1);

    expect((span.start + span.end) / 2, closeTo(0.5, 0.001));
  });
}
