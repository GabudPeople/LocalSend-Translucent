import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/config/liquid_glass.dart';
import 'package:localsend_app/config/theme.dart';
import 'package:localsend_app/model/persistence/color_mode.dart';
import 'package:localsend_app/provider/tv_provider.dart';
import 'package:localsend_app/util/native/liquid_glass_platform.dart';
import 'package:localsend_app/widget/big_button.dart';
import 'package:localsend_app/widget/custom_dropdown_button.dart';
import 'package:localsend_app/widget/list_tile/custom_list_tile.dart';
import 'package:refena_flutter/refena_flutter.dart';

void main() {
  group('LiquidGlass theme tokens', () {
    test('dark and light tokens match Argus liquidglass-v0.9.2 palette and radii', () {
      final dark = LiquidGlassTokens.dark();
      expect(dark.isDark, isTrue);
      expect(dark.accent, const Color(0xFF4CC2FF));
      expect(dark.onAccent, const Color(0xFF00213B));
      expect(dark.windowBg, const Color(0xFF101012));
      expect(dark.cardRadius, 12.0);
      expect(dark.elementRadius, 8.0);
      expect(dark.rimInsetCard, 10.0);
      expect(dark.rimInsetElement, 6.0);

      final light = LiquidGlassTokens.light();
      expect(light.isDark, isFalse);
      expect(light.accent, const Color(0xFF0067C0));
      expect(light.onAccent, const Color(0xFFFFFFFF));
      expect(light.windowBg, const Color(0xFFF3F3F3));
      expect(light.cardRadius, 12.0);
      expect(light.elementRadius, 8.0);

      final mid = dark.lerp(light, 0.5);
      expect(mid.accent, Color.lerp(dark.accent, light.accent, 0.5));
      expect(dark.copyWith(cardRadius: 16).cardRadius, 16);
    });

    test('getTheme configures LiquidGlass and leaves classic themes untouched', () {
      final darkGlass = getTheme(ColorMode.liquidGlass, Colors.teal, Brightness.dark, null, isTv: false);
      expect(darkGlass.extension<LiquidGlassTokens>()?.isDark, isTrue);
      expect(darkGlass.extension<LiquidGlassTokens>()?.flyout.a, closeTo(0xE6 / 255, 0.001));
      expect(darkGlass.extension<LiquidGlassTokens>()?.flyoutSolid.a, 1.0);
      expect(darkGlass.dialogTheme.backgroundColor, darkGlass.extension<LiquidGlassTokens>()?.flyoutSolid);
      expect(darkGlass.scaffoldBackgroundColor, Colors.transparent);
      expect(darkGlass.inputDecorationTheme.borderRadius, BorderRadius.circular(8));
      expect((darkGlass.cardTheme.shape as RoundedRectangleBorder).borderRadius, BorderRadius.circular(12));
      expect((darkGlass.dialogTheme.shape as RoundedRectangleBorder).borderRadius, BorderRadius.circular(12));

      final lightGlass = getTheme(ColorMode.liquidGlass, Colors.teal, Brightness.light, null, isTv: true, glassBlur: 6.0);
      expect(lightGlass.extension<LiquidGlassTokens>()?.isDark, isFalse);
      expect(lightGlass.extension<LiquidGlassTokens>()?.blurSigma, 6.0);
      expect(lightGlass.elevatedButtonTheme.style?.side?.resolve({WidgetState.focused}), isNotNull);

      final clampedGlass = getTheme(ColorMode.liquidGlass, Colors.teal, Brightness.dark, null, isTv: false, glassBlur: 99.0);
      expect(clampedGlass.extension<LiquidGlassTokens>()?.blurSigma, 32.0);

      for (final mode in [ColorMode.localsend, ColorMode.oled, ColorMode.yaru]) {
        final classic = getTheme(mode, Colors.teal, Brightness.dark, null, isTv: false);
        expect(classic.extension<LiquidGlassTokens>(), isNull);
      }

      final classicLocalSend = getTheme(ColorMode.localsend, Colors.teal, Brightness.light, null, isTv: false);
      expect(classicLocalSend.inputDecorationTheme.borderRadius, BorderRadius.circular(5));
    });
  });

  group('LiquidGlass widgets', () {
    for (final brightness in [Brightness.dark, Brightness.light]) {
      testWidgets('renders glass backdrop, cards, buttons, and dropdown in $brightness', (tester) async {
        var tapped = false;
        var selected = 'LiquidGlass';
        final theme = getTheme(ColorMode.liquidGlass, Colors.teal, brightness, null, isTv: false);

        await tester.pumpWidget(
          RefenaScope(
            overrides: [tvProvider.overrideWithValue(false)],
            child: MaterialApp(
              theme: theme,
              builder: (context, child) => LiquidGlassBackdropHost(child: child!),
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlassCard(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text('Glass Panel ($brightness)'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      CustomListTile(
                        icon: const Icon(Icons.laptop),
                        title: const Text('Workstation'),
                        subTitle: const Text('HTTPS'),
                        onTap: () => tapped = true,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          BigButton(
                            icon: Icons.file_copy,
                            label: 'File',
                            filled: false,
                            onTap: () => tapped = true,
                          ),
                          const SizedBox(width: 12),
                          BigButton(
                            icon: Icons.folder,
                            label: 'Folder',
                            filled: true,
                            onTap: () => tapped = true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: 200,
                        child: CustomDropdownButton<String>(
                          value: selected,
                          items: const [
                            DropdownMenuItem(value: 'LiquidGlass', child: Text('LiquidGlass')),
                            DropdownMenuItem(value: 'LocalSend', child: Text('LocalSend')),
                          ],
                          onChanged: (value) => selected = value,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GlassHighlightOverlay), findsWidgets);
        expect(find.byType(BackdropFilter), findsWidgets);

        await tester.tap(find.text('Workstation'));
        expect(tapped, isTrue);

        final bigButtonSize = tester.getSize(find.byType(BigButton).first);
        final elevatedInsideBigButton = tester.getSize(
          find.descendant(of: find.byType(BigButton).first, matching: find.byType(ElevatedButton)),
        );
        expect(elevatedInsideBigButton, bigButtonSize);

        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
      'syncs apply/setBlur on Windows and disables duplicate card blur when native backdrop is active',
      variant: TargetPlatformVariant.only(TargetPlatform.windows),
      (tester) async {
        const channel = MethodChannel('org.localsend.localsend_app/liquid_glass');
        final calls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (call.method == 'apply') {
            return true;
          }
          if (call.method == 'setBlur') {
            return true;
          }
          return null;
        });
        addTearDown(() async {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
          await LiquidGlassPlatform.apply(enabled: false, dark: true);
        });

        Widget buildApp(double blur) => RefenaScope(
          overrides: [tvProvider.overrideWithValue(false)],
          child: MaterialApp(
            theme: getTheme(ColorMode.liquidGlass, Colors.teal, Brightness.dark, null, isTv: false, glassBlur: blur),
            builder: (context, child) => LiquidGlassBackdropHost(child: child!),
            home: const Scaffold(
              body: GlassCard(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Native Glass'),
                ),
              ),
            ),
          ),
        );

        await tester.pumpWidget(buildApp(18.0));
        await tester.pumpAndSettle();

        expect(calls.map((c) => c.method), ['apply', 'setBlur']);
        expect(calls.first.arguments, {'enabled': true, 'dark': true, 'blur': 18.0});
        expect(calls.last.arguments, {'blur': 18.0});
        expect(find.byType(BackdropFilter), findsNothing);
        expect(LiquidGlassPlatform.nativeBackdropActive, isTrue);
        expect(LiquidGlassPlatform.nativeBlurAdjustable, isTrue);

        await tester.pumpWidget(buildApp(26.0));
        await tester.pumpAndSettle();

        expect(calls.last.method, 'setBlur');
        expect(calls.last.arguments, {'blur': 26.0});
        expect(find.byType(BackdropFilter), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
