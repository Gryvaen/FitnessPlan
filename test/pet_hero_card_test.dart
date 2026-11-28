import 'package:diet/domain/pet_growth.dart';
import 'package:diet/l10n/app_localizations.dart';
import 'package:diet/providers/app_providers.dart';
import 'package:diet/ui/ink/ink_icon.dart';
import 'package:diet/ui/profile/profile_page.dart';
import 'package:diet/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('pet entry is a custom ink card without stock controls', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          petEligibleProvider.overrideWithValue(true),
          petGrowthProvider.overrideWithValue(computePetGrowth(4)),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('zh'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: Padding(padding: EdgeInsets.all(20), child: PetHeroCard()),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    final card = find.byKey(const ValueKey('pet-ink-card'));
    expect(card, findsOneWidget);
    expect(tester.getSize(card).height, 138);
    expect(
      find.descendant(of: card, matching: find.byType(InkWell)),
      findsNothing,
    );
    expect(
      find.descendant(of: card, matching: find.byType(Card)),
      findsNothing,
    );
    final seal = tester.widget<InkSeal>(
      find.descendant(of: card, matching: find.byType(InkSeal)),
    );
    expect(seal.character, '卡');
    expect(find.text('奶狐 · Lv.11'), findsOneWidget);
    expect(find.byKey(const ValueKey('pet-thumb')), findsOneWidget);
    expect(find.byKey(const ValueKey('pet-layer-marks')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
