// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/app_info/widgets/road_scene.dart';
import 'package:mobile_app/features/auth/screens/login_screen.dart';
import 'helpers/auth_test_kit.dart';

const _phone = Size(360, 800);
const _login = LoginScreen(isRoot: true);

final _drawing = find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is RoadScenePainter);

double _progress(WidgetTester tester) =>
    (tester.widget<CustomPaint>(_drawing).painter! as RoadScenePainter)
        .progress
        .value;

void main() {
  testWidgets('araba 4 saniyede varır ve çizim durur', (tester) async {
    await AuthTestKit().pump(tester, _login, size: _phone);
    expect(tester.getSize(_drawing).height, 140);
    expect(_progress(tester), 0);
    await tester.pump(const Duration(milliseconds: 3900));
    expect(_progress(tester), inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_progress(tester), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('animasyonlar kapalıyken araba baştan varışta', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await AuthTestKit().pump(tester, _login, size: _phone);
    expect(_progress(tester), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('klavye açılınca yer tutmaz, form korunur, geri gelince yinelenmez',
      (tester) async {
    await AuthTestKit().pump(tester, _login, size: _phone);
    await tester.pumpAndSettle();
    final email = find.widgetWithText(TextFormField, 'E-posta');
    await tester.enterText(email, 'a@b.co');

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(_drawing, findsNothing);
    expect(tester.getSize(find.byType(RoadScene)).height, 0);
    expect(find.text('a@b.co'), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(
              find.descendant(of: email, matching: find.byType(EditableText)))
          .focusNode
          .hasFocus,
      isTrue,
    );

    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    expect(_progress(tester), 1);
  });

  for (final size in const [Size(360, 640), Size(800, 360), Size(1200, 800)]) {
    testWidgets('kısa ekranda ve yatay modda gizli $size', (tester) async {
      await AuthTestKit().pump(tester, _login, size: size);
      await tester.pumpAndSettle();
      expect(_drawing, findsNothing);
      expect(tester.getSize(find.byType(RoadScene)).height, 0);
    });
  }

  testWidgets('ekran okuyucudan gizli', (tester) async {
    await AuthTestKit().pump(tester, _login, size: _phone);
    expect(
      find.ancestor(of: _drawing, matching: find.byType(ExcludeSemantics)),
      findsWidgets,
    );
    await tester.pumpAndSettle();
  });

  for (final (lang, dark) in [('tr', false), ('en', true)]) {
    testWidgets('S02 360 dp ve 1,3 ölçekte taşmaz ($lang)', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await AuthTestKit()
          .pump(tester, _login, size: _phone, lang: lang, dark: dark);
      await tester.pumpAndSettle();
      expect(_drawing, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
