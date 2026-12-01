import 'package:bilerman_core/bilerman_core.dart';
import 'package:flutter/material.dart';

/// Минимализм: белый лист, чёрный текст, один акцент — красный флага. Всё, что
/// рисуется, — линией одного пера (түндүк, юрта, иконки). Солнечный жёлтый — только
/// у баланса. Без градиентов, свечений и теней: глубину дают отступы и размер шрифта.
/// [dark] — инверсия для редких тёмных поверхностей (тёмная тема не предусмотрена ТЗ).
/// Пары текст/фон дают контраст ≥ 4,5:1; верно/неверно различаются ещё значком,
/// подписью и движением.
@immutable
class BColors extends ThemeExtension<BColors> {
  const BColors({this.dark = false});

  final bool dark;

  // ── поверхности ──────────────────────────────────────────────────────────
  /// Фон экрана.
  Color get felt => dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);

  /// Поверхность плиток и групп (имя сохранено: «белая карточка» макета).
  Color get white => dark ? const Color(0xFF1C1C1C) : const Color(0xFFF3F2EE);

  /// Вторичная поверхность (нажатая плитка, дорожка).
  Color get sand => dark ? const Color(0xFF2A2A2A) : const Color(0xFFE9E7E1);
  Color get ink => dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
  Color get muted => dark ? const Color(0xFFA3A3A3) : const Color(0xFF6E6B65);

  /// Тонкие линии: незаполненное, разделители, контур недостающих частей юрты.
  Color get border => dark ? const Color(0xFF333333) : const Color(0xFFDDDAD2);
  Color get disabled => dark ? const Color(0xFF262626) : const Color(0xFFEEECE7);

  // ── акцент и смысловые цвета ─────────────────────────────────────────────
  /// Красный флага: главные действия, прогресс, новая часть юрты.
  Color get brand => const Color(0xFFD0102B);
  Color get brandPressed => const Color(0xFFA80C22);

  /// Солнце флага: только баланс.
  Color get gold => const Color(0xFFF2B705);
  Color get goldSoft => dark ? const Color(0xFF3A3110) : const Color(0xFFFFF3C4);
  Color get sky => dark ? const Color(0xFF7FB2CF) : const Color(0xFF1F5E8C);
  Color get skySoft => dark ? const Color(0xFF1C2A36) : const Color(0xFFE6EEF4);
  Color get success => dark ? const Color(0xFF5CC489) : const Color(0xFF16834A);
  Color get successSoft => dark ? const Color(0xFF16301F) : const Color(0xFFE2F2E8);
  Color get error => dark ? const Color(0xFFFF6B7D) : const Color(0xFFD0102B);
  Color get errorSoft => dark ? const Color(0xFF3A1419) : const Color(0xFFFBE4E7);

  /// Затемнение под диалогом.
  Color get scrim => const Color(0x66000000);

  // ── сцены (поля перетаскивания) ──────────────────────────────────────────
  Color get meadow => const Color(0xFFE6EEDF);
  Color get fence => const Color(0xFF8C6B45);
  Color get grass => const Color(0xFF8DAA7E);
  Color get penBg => const Color(0xFFEFF1E6);

  /// Метка игры — маленькие точки и обводка выбранного; на поверхностях не заливается.
  Color game(GameId g) => switch (g) {
    GameId.tuugandar => const Color(0xFF6E4C86),
    GameId.jylkychy => const Color(0xFF2C6B55),
    GameId.malchy => const Color(0xFF94601B),
    GameId.chechen => const Color(0xFF2B6584),
    GameId.dastorkon => const Color(0xFFA4402E),
  };

  /// Очень светлый тон игры — подложка миниатюры.
  Color gameSoft(GameId gameId) => switch (gameId) {
    GameId.tuugandar => const Color(0xFFF0EBF3),
    GameId.jylkychy => const Color(0xFFE9F0EB),
    GameId.malchy => const Color(0xFFF5EEE2),
    GameId.chechen => const Color(0xFFE8EFF3),
    GameId.dastorkon => const Color(0xFFF6EAE6),
  };

  @override
  BColors copyWith({bool? dark}) => BColors(dark: dark ?? this.dark);

  @override
  BColors lerp(BColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// Типографика: Golos Text — весь интерфейс; шкала 12/14/16/20/26/32 (+ 38),
/// заголовки жирные и плотные. Piazzolla курсивом — только пословицы и загадки:
/// голос народной мудрости. Цифры моноширинные — счёт не «прыгает».
@immutable
class BType extends ThemeExtension<BType> {
  const BType({required this.ink});

  final Color ink;

  static const family = 'Golos';
  static const serif = 'Piazzolla';

  static const _figures = [FontFeature.liningFigures(), FontFeature.tabularFigures()];

  TextStyle _s(String f, double size, double line, FontWeight w, {double spacing = 0, FontStyle? style}) => TextStyle(
    fontFamily: f,
    fontSize: size,
    height: line / size,
    fontWeight: w,
    fontStyle: style,
    color: ink,
    letterSpacing: spacing,
    fontFeatures: _figures,
  );

  /// 38/42 — главный заголовок экрана.
  TextStyle get hero => _s(family, 38, 42, FontWeight.w700, spacing: -1.2);

  /// 32/38 — название приложения, приветствие.
  TextStyle get display => _s(family, 32, 38, FontWeight.w700, spacing: -0.9);

  /// 26/32 — заголовки экранов.
  TextStyle get heading => _s(family, 26, 32, FontWeight.w700, spacing: -0.6);

  /// 20/26 — заголовки секций и карточек.
  TextStyle get section => _s(family, 20, 26, FontWeight.w600, spacing: -0.3);

  /// 21/28 — текст вопроса (≥ 16, ТЗ 4.7).
  TextStyle get question => _s(family, 21, 28, FontWeight.w600, spacing: -0.3);

  /// 24/32 — пословица и загадка.
  TextStyle get proverb => _s(serif, 24, 32, FontWeight.w500, style: FontStyle.italic);

  /// 16/24 — основной текст.
  TextStyle get body => _s(family, 16, 24, FontWeight.w400);

  /// 16/22 — кнопки, термины.
  TextStyle get button => _s(family, 16, 22, FontWeight.w600);

  /// 14/20 — второстепенный текст, переводы.
  TextStyle get secondary => _s(family, 14, 20, FontWeight.w400);

  /// 14/20 — компактные подписи кнопок.
  TextStyle get secondaryStrong => _s(family, 14, 20, FontWeight.w600);

  /// 12/18 — подписи.
  TextStyle get caption => _s(family, 12, 18, FontWeight.w400);

  /// 12/16 — плотные подписи HUD.
  TextStyle get captionTight => _s(family, 12, 16, FontWeight.w500);

  /// Число в HUD и наградах.
  TextStyle get number => _s(family, 16, 20, FontWeight.w600);

  @override
  BType copyWith({Color? ink}) => BType(ink: ink ?? this.ink);

  @override
  BType lerp(BType? other, double t) => this;
}

/// Сетка, радиусы, размеры касания.
abstract final class BShape {
  static const gutter = 20.0;
  static const s4 = 4.0;
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s24 = 24.0;
  static const s32 = 32.0;
  static const s48 = 48.0;

  static const rAnswer = 16.0;
  static const rGameCard = 20.0;
  static const rCard = 24.0;
  static const rBack = 24.0;
  static const rChip = 999.0;

  static const minTap = 48.0;
  static const buttonHeight = 56.0;
  static const pen = 96.0;
  static const dragItem = 64.0;
  static const person = 72.0;

  /// Тень только у того, что поднято над полем (перетаскиваемый предмет, диалог).
  static const softShadow = [BoxShadow(color: Color(0x14000000), offset: Offset(0, 6), blurRadius: 18)];
  static const sceneShadow = softShadow;
}

/// Язык движения: короткие отклики на касание, линия, которая дорисовывается,
/// плавная смена задания. Всё конечно; упрощённая графика и reduce motion — мгновенно.
abstract final class BMotion {
  static const press = Duration(milliseconds: 110);
  static const hint = Duration(milliseconds: 220);
  static const returnItem = Duration(milliseconds: 220);
  static const drop = Duration(milliseconds: 260);
  static const sheet = Duration(milliseconds: 320);
  static const wrong = Duration(milliseconds: 420);
  static const combo = Duration(milliseconds: 520);
  static const helped = Duration(milliseconds: 400);
  static const perfect = Duration(milliseconds: 450);
  static const correct = Duration(milliseconds: 650);
  static const yurtPart = Duration(milliseconds: 900);
  static const grow = Duration(milliseconds: 420);
  static const toast = Duration(milliseconds: 180);
  static const toastHold = Duration(seconds: 2);
  static const page = Duration(milliseconds: 380);

  /// Рисунок линией (түндүк, юрта).
  static const draw = Duration(milliseconds: 1400);

  /// Короткое «выбрано» перед раскрытием ответа (A-06).
  static const reveal = Duration(milliseconds: 260);
  static const out = Curves.easeOutCubic;
  static const back = Curves.easeOutBack;

  /// Подчёркнутое замедление (вход экранов и листов).
  static const emphasized = Cubic(0.2, 0, 0, 1);
}
