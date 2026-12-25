import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/discovery.dart';
import 'package:offerbird/ui/surfaces.dart';

void main() {
  testWidgets('all supported sources and platforms render brand icons', (
    tester,
  ) async {
    final allSupported = [...sources.keys, ...platformSources.keys];

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Wrap(
                children: [for (final name in allSupported) Logo(name)],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.business_rounded), findsNothing);
    expect(
      find.byType(SvgPicture).evaluate().length +
          find.byType(Image).evaluate().length,
      allSupported.length,
    );
  });

  testWidgets('custom company uses default company avatar', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                Logo('自定义科技'),
                Logo('牛客', colorOverride: Color(0xFF3366FF)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.business_rounded), findsNWidgets(2));
    expect(find.byType(SvgPicture), findsNothing);
    expect(find.byType(Image), findsNothing);
  });
}
