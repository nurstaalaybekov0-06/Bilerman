import 'package:bilerman/ui/kit/controls.dart';
import 'package:bilerman/ui/kit/feedback.dart';
import 'package:bilerman/ui/kit/hud.dart';
import 'package:bilerman/ui/kit/icons.dart';
import 'package:bilerman/ui/kit/vector_art.dart';
import 'package:bilerman/l10n/app_localizations.dart';
import 'package:bilerman/ui/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('REQ-4.7-01: кит макета — ою, иконки, логотип, кнопки, HUD, плитки ответа (golden)', (tester) async {
    tester.view.physicalSize = const Size(390, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ky'),
        supportedLocales: L10n.supportedLocales,
        localizationsDelegates: L10n.localizationsDelegates,
        home: Builder(
          builder: (context) {
            final c = context.colors;
            return Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const OrnamentBand(),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [for (final i in BIcon.values) BIconView(i, size: 28, color: c.ink)],
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [LogoTunduk(size: 72), StarMark(size: 40), TeaMark(size: 40)],
                    ),
                    const SizedBox(height: 8),
                    BButton(label: 'Баштоо', onPressed: () {}),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: BButton.secondary(label: 'Башкы бет', onPressed: () {}),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(child: BButton(label: 'Текшерүү', onPressed: null)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        const ComboBadge(streak: 3, multiplier: 1.5, simple: true),
                        HintChip(state: HintChipState.available, price: 20, used: 0, limit: 3, onTap: () {}),
                        HintChip(state: HintChipState.forbidden, price: 20, used: 0, limit: 3, onTap: () {}),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AnswerGrid(
                      children: [
                        for (final (term, ru, state) in [
                          ('Таяке', 'дядя по матери', AnswerState.normal),
                          ('Жээн', 'племянник', AnswerState.correct),
                          ('Чоң ата', 'дедушка', AnswerState.wrong),
                          ('Чоң эне', 'бабушка', AnswerState.eliminated),
                        ])
                          AnswerTile(term: term, translation: ru, state: state, onTap: () {}, simple: true),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await expectLater(find.byType(Scaffold), matchesGoldenFile('goldens/kit.png'));
  });
}
