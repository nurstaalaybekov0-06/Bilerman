import 'package:bilerman/ui/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('REQ-4.6-06: Golos Text и Piazzolla рисуют ң ө ү Ң Ө Ү во всех стилях шкалы (golden)', (tester) async {
    tester.view.physicalSize = const Size(390, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: Builder(
          builder: (context) {
            final t = context.type;
            return Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Бүгүн үйрөнөбүз', style: t.hero),
                    Text('Билерман', style: t.display.copyWith(color: context.colors.brand)),
                    Text('Кош келиңиз!', style: t.heading),
                    Text('Деңгээлдер · Түндүк · Өтүлдү', style: t.section),
                    Text('Белгиленген адам сага ким болот?', style: t.question),
                    Text('Кийинки · Кайын эне · Күйөө бала', style: t.button),
                    Text('Профиль түзүңүз — каттоосуз, баары телефонуңузда сакталат.', style: t.body),
                    Text('Жакшы сөз — жарым ырыс', style: t.proverb),
                    Text('ҢӨҮ ңөү — Golos 400 / 14 · 340 ×1,5', style: t.secondary),
                    Text('ҢӨҮ ңөү — Golos 600 / 14', style: t.secondaryStrong),
                    Text('ҢӨҮ ңөү — Golos 400 / 12', style: t.caption),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await expectLater(find.byType(Scaffold), matchesGoldenFile('goldens/typography.png'));
  });
}
