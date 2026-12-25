import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/discovery.dart';
import 'package:offerbird/model.dart';
import 'package:offerbird/pages/edit_page.dart';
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

  testWidgets('logo resolves by source channel over company name', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                Logo('美团', source: '美团官网'),
                Logo('某某科技', source: 'BOSS 直聘'),
                Logo('美团', source: 'boss'),
                Logo('任意公司', source: '牛客'),
                Logo('腾讯', source: '腾讯校招'),
                Logo('华为', source: '国家大学生就业平台'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.business_rounded), findsNothing);

    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    String assetNameOf(ImageProvider provider) => switch (provider) {
      ResizeImage(:final imageProvider) => assetNameOf(imageProvider),
      AssetImage(:final assetName) => assetName,
      _ => '',
    };
    final imageAssets = images.map((img) => assetNameOf(img.image)).toList();
    expect(imageAssets, [
      'assets/icons/boss.png',
      'assets/icons/boss.png',
      'assets/icons/nowcoder.png',
    ]);
    expect(find.byType(SvgPicture), findsNWidgets(3));
  });

  testWidgets('custom company or unrecognized channel uses default avatar', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                Logo('自定义科技'),
                Logo('自定义科技', source: ''),
                Logo('美团', source: '内推'),
                Logo('牛客', colorOverride: Color(0xFF3366FF)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.business_rounded), findsNWidgets(4));
    expect(find.byType(SvgPicture), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  test('logoSourceFor prefers explicit icon over channel', () {
    final fromChannel = Application(
      '美团',
      '客户端',
      '北京',
      '2026 秋招',
      [event('已投递', '已投递', '2026-12-25')],
      info: {'channel': 'BOSS 直聘'},
    );
    expect(logoSourceFor(fromChannel), 'BOSS 直聘');

    final explicitBrand = Application(
      '自定义公司',
      '前端',
      '上海',
      '2026 秋招',
      [event('已投递', '已投递', '2026-12-25')],
      info: {'channel': '内推', 'icon': '牛客'},
    );
    expect(logoSourceFor(explicitBrand), '牛客');

    final forcedDefault = Application(
      '美团',
      '后端',
      '北京',
      '2026 秋招',
      [event('已投递', '已投递', '2026-12-25')],
      info: {'channel': 'BOSS 直聘', 'icon': defaultLogoIconKey},
    );
    expect(logoSourceFor(forcedDefault), '');
  });

  testWidgets('EditPage defaults to default icon and lets user pick brand icon', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const EditPage(batch: '2026 秋招'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('岗位图标'), findsOneWidget);
    expect(find.text('默认图标'), findsOneWidget);
    expect(find.byIcon(Icons.business_rounded), findsOneWidget);

    await tester.tap(find.text('岗位图标'));
    await tester.pumpAndSettle();

    expect(find.text('选择岗位图标'), findsOneWidget);
    await tester.tap(find.text('BOSS 直聘'));
    await tester.pumpAndSettle();

    expect(find.text('BOSS 直聘'), findsOneWidget);
    final img = tester.widget<Image>(find.byType(Image));
    final provider = img.image is ResizeImage
        ? (img.image as ResizeImage).imageProvider
        : img.image;
    expect((provider as AssetImage).assetName, 'assets/icons/boss.png');
  });
}
