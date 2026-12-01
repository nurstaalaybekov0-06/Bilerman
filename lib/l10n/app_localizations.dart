import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ky.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L10n
/// returned by `L10n.of(context)`.
///
/// Applications need to include `L10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L10n.localizationsDelegates,
///   supportedLocales: L10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L10n.supportedLocales
/// property.
abstract class L10n {
  L10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L10n of(BuildContext context) {
    return Localizations.of<L10n>(context, L10n)!;
  }

  static const LocalizationsDelegate<L10n> delegate = _L10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ky'), Locale('ru')];

  /// No description provided for @appTitle.
  ///
  /// In ky, this message translates to:
  /// **'Билерман'**
  String get appTitle;

  /// No description provided for @splashTagline.
  ///
  /// In ky, this message translates to:
  /// **'Билим — боз үйүңдүн негизи'**
  String get splashTagline;

  /// No description provided for @welcomeTitle.
  ///
  /// In ky, this message translates to:
  /// **'Кош келиңиз!'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In ky, this message translates to:
  /// **'Бүгүн эмнени үйрөнөбүз?'**
  String get welcomeSubtitle;

  /// No description provided for @nameLabel.
  ///
  /// In ky, this message translates to:
  /// **'Атыңыз'**
  String get nameLabel;

  /// No description provided for @avatarLabel.
  ///
  /// In ky, this message translates to:
  /// **'Аватар тандаңыз'**
  String get avatarLabel;

  /// No description provided for @languageLabel.
  ///
  /// In ky, this message translates to:
  /// **'Тил / Язык'**
  String get languageLabel;

  /// No description provided for @langKy.
  ///
  /// In ky, this message translates to:
  /// **'Кыргызча'**
  String get langKy;

  /// No description provided for @langRu.
  ///
  /// In ky, this message translates to:
  /// **'Русский'**
  String get langRu;

  /// No description provided for @start.
  ///
  /// In ky, this message translates to:
  /// **'Баштоо'**
  String get start;

  /// No description provided for @back.
  ///
  /// In ky, this message translates to:
  /// **'Артка'**
  String get back;

  /// No description provided for @greeting.
  ///
  /// In ky, this message translates to:
  /// **'Салам, {name}!'**
  String greeting(String name);

  /// No description provided for @greetingSubtitle.
  ///
  /// In ky, this message translates to:
  /// **'Бүгүн үйрөнөбүз'**
  String get greetingSubtitle;

  /// No description provided for @balanceSemantics.
  ///
  /// In ky, this message translates to:
  /// **'Баланс: {n} чүкө'**
  String balanceSemantics(int n);

  /// No description provided for @chukoLabel.
  ///
  /// In ky, this message translates to:
  /// **'Чүкө'**
  String get chukoLabel;

  /// No description provided for @yurtCardTitle.
  ///
  /// In ky, this message translates to:
  /// **'Боз үйүң'**
  String get yurtCardTitle;

  /// No description provided for @gameUnavailable.
  ///
  /// In ky, this message translates to:
  /// **'Оюн убактылуу жеткиликсиз'**
  String get gameUnavailable;

  /// No description provided for @ok.
  ///
  /// In ky, this message translates to:
  /// **'Макул'**
  String get ok;

  /// No description provided for @gameTuugandar.
  ///
  /// In ky, this message translates to:
  /// **'Туугандар'**
  String get gameTuugandar;

  /// No description provided for @gameTuugandarSubtitle.
  ///
  /// In ky, this message translates to:
  /// **'Туугандык терминдер'**
  String get gameTuugandarSubtitle;

  /// No description provided for @gameJylkychy.
  ///
  /// In ky, this message translates to:
  /// **'Жылкычы'**
  String get gameJylkychy;

  /// No description provided for @gameJylkychySubtitle.
  ///
  /// In ky, this message translates to:
  /// **'Жылкынын түстөрү'**
  String get gameJylkychySubtitle;

  /// No description provided for @gameMalchy.
  ///
  /// In ky, this message translates to:
  /// **'Малчы'**
  String get gameMalchy;

  /// No description provided for @gameMalchySubtitle.
  ///
  /// In ky, this message translates to:
  /// **'Малдын жаш курагы'**
  String get gameMalchySubtitle;

  /// No description provided for @gameChechen.
  ///
  /// In ky, this message translates to:
  /// **'Чечен'**
  String get gameChechen;

  /// No description provided for @gameChechenSubtitle.
  ///
  /// In ky, this message translates to:
  /// **'Макал жана табышмак'**
  String get gameChechenSubtitle;

  /// No description provided for @gameDastorkon.
  ///
  /// In ky, this message translates to:
  /// **'Дасторкон'**
  String get gameDastorkon;

  /// No description provided for @gameDastorkonSubtitle.
  ///
  /// In ky, this message translates to:
  /// **'Устукан салты'**
  String get gameDastorkonSubtitle;

  /// No description provided for @levelN.
  ///
  /// In ky, this message translates to:
  /// **'{n}-деңгээл'**
  String levelN(int n);

  /// No description provided for @hint.
  ///
  /// In ky, this message translates to:
  /// **'Кеңеш'**
  String get hint;

  /// No description provided for @hintSemantics.
  ///
  /// In ky, this message translates to:
  /// **'Кеңеш, баасы {price} упай'**
  String hintSemantics(int price);

  /// No description provided for @hintUsed.
  ///
  /// In ky, this message translates to:
  /// **'Жардам колдонулду'**
  String get hintUsed;

  /// No description provided for @streak.
  ///
  /// In ky, this message translates to:
  /// **'Катар {n}'**
  String streak(int n);

  /// No description provided for @multiplier.
  ///
  /// In ky, this message translates to:
  /// **'×{value}'**
  String multiplier(String value);

  /// No description provided for @correctTitle.
  ///
  /// In ky, this message translates to:
  /// **'Туура!'**
  String get correctTitle;

  /// No description provided for @wrongTitle.
  ///
  /// In ky, this message translates to:
  /// **'Туура эмес'**
  String get wrongTitle;

  /// No description provided for @timeoutTitle.
  ///
  /// In ky, this message translates to:
  /// **'Убакыт бүттү'**
  String get timeoutTitle;

  /// No description provided for @correctAnswer.
  ///
  /// In ky, this message translates to:
  /// **'Туура жооп: {answer}'**
  String correctAnswer(String answer);

  /// No description provided for @treeYou.
  ///
  /// In ky, this message translates to:
  /// **'Сен'**
  String get treeYou;

  /// No description provided for @treeWho.
  ///
  /// In ky, this message translates to:
  /// **'Ким?'**
  String get treeWho;

  /// No description provided for @newPart.
  ///
  /// In ky, this message translates to:
  /// **'Жаңы бөлүк: {part}!'**
  String newPart(String part);

  /// No description provided for @toHome.
  ///
  /// In ky, this message translates to:
  /// **'Башкы бетке'**
  String get toHome;

  /// No description provided for @playAgain.
  ///
  /// In ky, this message translates to:
  /// **'Дагы бир жолу'**
  String get playAgain;

  /// No description provided for @tabHome.
  ///
  /// In ky, this message translates to:
  /// **'Башкы бет'**
  String get tabHome;

  /// No description provided for @tabProfile.
  ///
  /// In ky, this message translates to:
  /// **'Профиль'**
  String get tabProfile;

  /// No description provided for @partKerege.
  ///
  /// In ky, this message translates to:
  /// **'Кереге'**
  String get partKerege;

  /// No description provided for @partKeregeDesc.
  ///
  /// In ky, this message translates to:
  /// **'Кереге'**
  String get partKeregeDesc;

  /// No description provided for @partUuk.
  ///
  /// In ky, this message translates to:
  /// **'Уук'**
  String get partUuk;

  /// No description provided for @partUukDesc.
  ///
  /// In ky, this message translates to:
  /// **'Уук'**
  String get partUukDesc;

  /// No description provided for @partEshik.
  ///
  /// In ky, this message translates to:
  /// **'Эшик'**
  String get partEshik;

  /// No description provided for @partEshikDesc.
  ///
  /// In ky, this message translates to:
  /// **'Эшик'**
  String get partEshikDesc;

  /// No description provided for @partTuurduk.
  ///
  /// In ky, this message translates to:
  /// **'Туурдук'**
  String get partTuurduk;

  /// No description provided for @partTuurdukDesc.
  ///
  /// In ky, this message translates to:
  /// **'Туурдук'**
  String get partTuurdukDesc;

  /// No description provided for @partChiy.
  ///
  /// In ky, this message translates to:
  /// **'Чий'**
  String get partChiy;

  /// No description provided for @partChiyDesc.
  ///
  /// In ky, this message translates to:
  /// **'Чий'**
  String get partChiyDesc;

  /// No description provided for @partTunduk.
  ///
  /// In ky, this message translates to:
  /// **'Түндүк'**
  String get partTunduk;

  /// No description provided for @partTundukDesc.
  ///
  /// In ky, this message translates to:
  /// **'Түндүк'**
  String get partTundukDesc;

  /// No description provided for @settingsTitle.
  ///
  /// In ky, this message translates to:
  /// **'Жөндөөлөр'**
  String get settingsTitle;

  /// No description provided for @soundTitle.
  ///
  /// In ky, this message translates to:
  /// **'Үн'**
  String get soundTitle;

  /// No description provided for @hapticsTitle.
  ///
  /// In ky, this message translates to:
  /// **'Дирилдөө'**
  String get hapticsTitle;

  /// No description provided for @simpleGraphicsTitle.
  ///
  /// In ky, this message translates to:
  /// **'Жөнөкөй графика'**
  String get simpleGraphicsTitle;

  /// No description provided for @simpleGraphicsSubtitle.
  ///
  /// In ky, this message translates to:
  /// **'Оюндагы ашыкча анимациялар өчөт.'**
  String get simpleGraphicsSubtitle;

  /// No description provided for @resetTitle.
  ///
  /// In ky, this message translates to:
  /// **'Прогрессти тазалоо'**
  String get resetTitle;

  /// No description provided for @resetSubtitle.
  ///
  /// In ky, this message translates to:
  /// **'Деңгээлдер, боз үй, каталар жана упайлар тазаланат.'**
  String get resetSubtitle;

  /// No description provided for @resetConfirmTitle.
  ///
  /// In ky, this message translates to:
  /// **'Прогрессти тазалайсызбы?'**
  String get resetConfirmTitle;

  /// No description provided for @resetConfirmBody.
  ///
  /// In ky, this message translates to:
  /// **'Бардык деңгээлдер, боз үйдүн бөлүктөрү, каталар жана упайлар нөлгө түшөт.'**
  String get resetConfirmBody;

  /// No description provided for @resetConfirm.
  ///
  /// In ky, this message translates to:
  /// **'Ооба, тазалоо'**
  String get resetConfirm;

  /// No description provided for @resetDone.
  ///
  /// In ky, this message translates to:
  /// **'Прогресс тазаланды'**
  String get resetDone;

  /// No description provided for @cancel.
  ///
  /// In ky, this message translates to:
  /// **'Жок, калтыруу'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In ky, this message translates to:
  /// **'Сактоо'**
  String get save;

  /// No description provided for @exitRoundTitle.
  ///
  /// In ky, this message translates to:
  /// **'Раунддан чыгасызбы?'**
  String get exitRoundTitle;

  /// No description provided for @exitRoundBody.
  ///
  /// In ky, this message translates to:
  /// **'Алынган упайлар жана төлөнгөн жардамдар сакталат. Деңгээлдин бонусу берилбейт.'**
  String get exitRoundBody;

  /// No description provided for @exitRound.
  ///
  /// In ky, this message translates to:
  /// **'Чыгуу'**
  String get exitRound;

  /// No description provided for @stay.
  ///
  /// In ky, this message translates to:
  /// **'Калуу'**
  String get stay;

  /// No description provided for @avatarHorse.
  ///
  /// In ky, this message translates to:
  /// **'Жылкы'**
  String get avatarHorse;

  /// No description provided for @avatarSheep.
  ///
  /// In ky, this message translates to:
  /// **'Кой'**
  String get avatarSheep;

  /// No description provided for @avatarYurt.
  ///
  /// In ky, this message translates to:
  /// **'Боз үй'**
  String get avatarYurt;

  /// No description provided for @avatarBowl.
  ///
  /// In ky, this message translates to:
  /// **'Чыны'**
  String get avatarBowl;

  /// No description provided for @avatarStar.
  ///
  /// In ky, this message translates to:
  /// **'Жылдыз'**
  String get avatarStar;

  /// No description provided for @loading.
  ///
  /// In ky, this message translates to:
  /// **'Жүктөлүүдө…'**
  String get loading;

  /// No description provided for @levelNoContent.
  ///
  /// In ky, this message translates to:
  /// **'Мазмун жетишсиз'**
  String get levelNoContent;

  /// No description provided for @modeMakal.
  ///
  /// In ky, this message translates to:
  /// **'Макал'**
  String get modeMakal;

  /// No description provided for @modeTabyshmak.
  ///
  /// In ky, this message translates to:
  /// **'Табышмак'**
  String get modeTabyshmak;

  /// No description provided for @saveFailed.
  ///
  /// In ky, this message translates to:
  /// **'Жооп сакталган жок. Телефондо орун бар экенин текшериңиз.'**
  String get saveFailed;

  /// No description provided for @loadFailed.
  ///
  /// In ky, this message translates to:
  /// **'Колдонмонун файлдары бузулган. Колдонмону кайра орнотуңуз.'**
  String get loadFailed;

  /// No description provided for @dishBonus.
  ///
  /// In ky, this message translates to:
  /// **'Табак толук туура: +{n}'**
  String dishBonus(int n);

  /// No description provided for @dishFailed.
  ///
  /// In ky, this message translates to:
  /// **'Коноктор капа болушту — табак өтпөй калды.'**
  String get dishFailed;

  /// No description provided for @horseNotPlaced.
  ///
  /// In ky, this message translates to:
  /// **'Үлгүрбөдүң'**
  String get horseNotPlaced;

  /// No description provided for @dailyTitle.
  ///
  /// In ky, this message translates to:
  /// **'Күн тапшырмасы'**
  String get dailyTitle;

  /// No description provided for @dailyDone.
  ///
  /// In ky, this message translates to:
  /// **'Бүгүнкү тапшырма аткарылды. Эртең кел!'**
  String get dailyDone;

  /// No description provided for @examTitle.
  ///
  /// In ky, this message translates to:
  /// **'Финал'**
  String get examTitle;

  /// No description provided for @examNoContent.
  ///
  /// In ky, this message translates to:
  /// **'Сынакка 3-деңгээлдин тапшырмалары жетишсиз'**
  String get examNoContent;

  /// No description provided for @continueRun.
  ///
  /// In ky, this message translates to:
  /// **'Улантуу'**
  String get continueRun;

  /// No description provided for @personMale.
  ///
  /// In ky, this message translates to:
  /// **'Эркек киши'**
  String get personMale;

  /// No description provided for @personFemale.
  ///
  /// In ky, this message translates to:
  /// **'Аял киши'**
  String get personFemale;

  /// No description provided for @findHint.
  ///
  /// In ky, this message translates to:
  /// **'Тууганды бас, анан «Текшерүү»'**
  String get findHint;

  /// No description provided for @roleMale.
  ///
  /// In ky, this message translates to:
  /// **'Сен — уул'**
  String get roleMale;

  /// No description provided for @roleFemale.
  ///
  /// In ky, this message translates to:
  /// **'Сен — кыз'**
  String get roleFemale;

  /// No description provided for @checkButton.
  ///
  /// In ky, this message translates to:
  /// **'Текшерүү'**
  String get checkButton;

  /// No description provided for @buildTreeHint.
  ///
  /// In ky, this message translates to:
  /// **'Терминдерди даракка сүйрөп кой же басып кой'**
  String get buildTreeHint;

  /// No description provided for @catchFirst.
  ///
  /// In ky, this message translates to:
  /// **'Адегенде басып карма'**
  String get catchFirst;

  /// No description provided for @guestArrived.
  ///
  /// In ky, this message translates to:
  /// **'Конок келди: {name}'**
  String guestArrived(String name);

  /// Предложение упрощённой графики при низкой частоте кадров (ТЗ 4.9)
  ///
  /// In ky, this message translates to:
  /// **'Оюн жай иштеп жатат. Жөнөкөй графиканы күйгүзөсүңбү?'**
  String get perfPrompt;

  /// Предложение упрощённой графики при низкой частоте кадров (ТЗ 4.9)
  ///
  /// In ky, this message translates to:
  /// **'Күйгүзүү'**
  String get perfPromptAction;

  /// No description provided for @findPrompt.
  ///
  /// In ky, this message translates to:
  /// **'Даракта «{term}» кайсы?'**
  String findPrompt(String term);

  /// No description provided for @welcomeNote.
  ///
  /// In ky, this message translates to:
  /// **'Каттоо талап кылынбайт. Профиль ушул түзмөктө сакталат.'**
  String get welcomeNote;

  /// No description provided for @nameError.
  ///
  /// In ky, this message translates to:
  /// **'Атыңызды жазыңыз'**
  String get nameError;

  /// No description provided for @avatarTitle.
  ///
  /// In ky, this message translates to:
  /// **'Аватар'**
  String get avatarTitle;

  /// No description provided for @gamesHeader.
  ///
  /// In ky, this message translates to:
  /// **'Оюндар · {n} оюн'**
  String gamesHeader(int n);

  /// No description provided for @levelsProgress.
  ///
  /// In ky, this message translates to:
  /// **'Деңгээлдер: {passed}/{total}'**
  String levelsProgress(int passed, int total);

  /// No description provided for @partsOf.
  ///
  /// In ky, this message translates to:
  /// **'{n} / {total} бөлүк'**
  String partsOf(int n, int total);

  /// No description provided for @partsCollected.
  ///
  /// In ky, this message translates to:
  /// **'{n} / {total} бөлүк чогулду'**
  String partsCollected(int n, int total);

  /// No description provided for @yurtNoteEmpty.
  ///
  /// In ky, this message translates to:
  /// **'Алгачкы бөлүккө жол ач!'**
  String get yurtNoteEmpty;

  /// No description provided for @yurtNoteEach.
  ///
  /// In ky, this message translates to:
  /// **'Ар бир оюн — жаңы бөлүк'**
  String get yurtNoteEach;

  /// No description provided for @yurtNoteFinal.
  ///
  /// In ky, this message translates to:
  /// **'Түндүк — финал үчүн гана'**
  String get yurtNoteFinal;

  /// No description provided for @yurtNoteComplete.
  ///
  /// In ky, this message translates to:
  /// **'Боз үйүң чогулду!'**
  String get yurtNoteComplete;

  /// No description provided for @tabProgress.
  ///
  /// In ky, this message translates to:
  /// **'Прогресс'**
  String get tabProgress;

  /// No description provided for @tabSettings.
  ///
  /// In ky, this message translates to:
  /// **'Жөндөөлөр'**
  String get tabSettings;

  /// No description provided for @seriesCount.
  ///
  /// In ky, this message translates to:
  /// **'{n} катары'**
  String seriesCount(int n);

  /// No description provided for @hintReasonLow.
  ///
  /// In ky, this message translates to:
  /// **'{price} упай керек'**
  String hintReasonLow(int price);

  /// No description provided for @hintReasonLimit.
  ///
  /// In ky, this message translates to:
  /// **'{limit}/{limit} · Чекке жетти'**
  String hintReasonLimit(int limit);

  /// No description provided for @hintReasonOption.
  ///
  /// In ky, this message translates to:
  /// **'Бир туура эмес жооп алынды'**
  String get hintReasonOption;

  /// No description provided for @hintSelectFirst.
  ///
  /// In ky, this message translates to:
  /// **'Адегенде танда'**
  String get hintSelectFirst;

  /// No description provided for @hintsForbidden.
  ///
  /// In ky, this message translates to:
  /// **'Жардам жок'**
  String get hintsForbidden;

  /// No description provided for @chooseAnswer.
  ///
  /// In ky, this message translates to:
  /// **'Жоопту тандаңыз'**
  String get chooseAnswer;

  /// No description provided for @repeatProgress.
  ///
  /// In ky, this message translates to:
  /// **'Кайталоо · {done}/{total} жардамсыз'**
  String repeatProgress(int done, int total);

  /// No description provided for @progressRepeat.
  ///
  /// In ky, this message translates to:
  /// **'{i}/{n} · Кайталоо'**
  String progressRepeat(int i, int n);

  /// No description provided for @progressCount.
  ///
  /// In ky, this message translates to:
  /// **'{i}/{n}'**
  String progressCount(int i, int n);

  /// No description provided for @timerSemantics.
  ///
  /// In ky, this message translates to:
  /// **'Калды {n} секунд'**
  String timerSemantics(int n);

  /// No description provided for @secondsShort.
  ///
  /// In ky, this message translates to:
  /// **'{n} с'**
  String secondsShort(int n);

  /// No description provided for @speedBonusOpen.
  ///
  /// In ky, this message translates to:
  /// **'Тез +{n}'**
  String speedBonusOpen(int n);

  /// No description provided for @speedBonusClosed.
  ///
  /// In ky, this message translates to:
  /// **'+{n} жок'**
  String speedBonusClosed(int n);

  /// No description provided for @correctShort.
  ///
  /// In ky, this message translates to:
  /// **'Туура'**
  String get correctShort;

  /// No description provided for @wrongShort.
  ///
  /// In ky, this message translates to:
  /// **'Туура эмес'**
  String get wrongShort;

  /// No description provided for @answerRemoved.
  ///
  /// In ky, this message translates to:
  /// **'Алынды'**
  String get answerRemoved;

  /// No description provided for @expertNote.
  ///
  /// In ky, this message translates to:
  /// **'Үлгү · эксперт текшерет'**
  String get expertNote;

  /// No description provided for @expertNoteSentence.
  ///
  /// In ky, this message translates to:
  /// **'Үлгү — эксперт текшерет.'**
  String get expertNoteSentence;

  /// No description provided for @gainAnswer.
  ///
  /// In ky, this message translates to:
  /// **'Жооп +{n}'**
  String gainAnswer(int n);

  /// No description provided for @gainSpeed.
  ///
  /// In ky, this message translates to:
  /// **'тез +{n}'**
  String gainSpeed(int n);

  /// No description provided for @streakReset.
  ///
  /// In ky, this message translates to:
  /// **'Комбо нөлгө түштү'**
  String get streakReset;

  /// No description provided for @nextButton.
  ///
  /// In ky, this message translates to:
  /// **'Кийинки'**
  String get nextButton;

  /// No description provided for @roleTitle.
  ///
  /// In ky, this message translates to:
  /// **'Раунддагы ролуң'**
  String get roleTitle;

  /// No description provided for @roleGirl.
  ///
  /// In ky, this message translates to:
  /// **'Кыз'**
  String get roleGirl;

  /// No description provided for @roleBoy.
  ///
  /// In ky, this message translates to:
  /// **'Уул'**
  String get roleBoy;

  /// No description provided for @roleSelected.
  ///
  /// In ky, this message translates to:
  /// **'Тандалды'**
  String get roleSelected;

  /// No description provided for @roleChoose.
  ///
  /// In ky, this message translates to:
  /// **'Танда'**
  String get roleChoose;

  /// No description provided for @firstPassBonus.
  ///
  /// In ky, this message translates to:
  /// **'Биринчи өтүү: +{a} / +{b} / +{c}'**
  String firstPassBonus(int a, int b, int c);

  /// No description provided for @passPreviousLevel.
  ///
  /// In ky, this message translates to:
  /// **'Адегенде мурунку деңгээлди өт'**
  String get passPreviousLevel;

  /// No description provided for @modeRoundInfo.
  ///
  /// In ky, this message translates to:
  /// **'{n} тапшырма · {need}/{n}'**
  String modeRoundInfo(int n, int need);

  /// No description provided for @levelButtonSemantics.
  ///
  /// In ky, this message translates to:
  /// **'{n}-деңгээл, {state}'**
  String levelButtonSemantics(int n, String state);

  /// No description provided for @levelStatePassed.
  ///
  /// In ky, this message translates to:
  /// **'өтүлдү'**
  String get levelStatePassed;

  /// No description provided for @levelStateOpen.
  ///
  /// In ky, this message translates to:
  /// **'ачык'**
  String get levelStateOpen;

  /// No description provided for @levelStateLocked.
  ///
  /// In ky, this message translates to:
  /// **'жабык'**
  String get levelStateLocked;

  /// No description provided for @profileTitle.
  ///
  /// In ky, this message translates to:
  /// **'Профиль'**
  String get profileTitle;

  /// No description provided for @profileMotto.
  ///
  /// In ky, this message translates to:
  /// **'Билимге бир кадам'**
  String get profileMotto;

  /// No description provided for @editProfile.
  ///
  /// In ky, this message translates to:
  /// **'Профилди өзгөртүү'**
  String get editProfile;

  /// No description provided for @profileLocal.
  ///
  /// In ky, this message translates to:
  /// **'Профиль ушул түзмөктө гана. Каттоо талап кылынбайт.'**
  String get profileLocal;

  /// No description provided for @progressTitle.
  ///
  /// In ky, this message translates to:
  /// **'Прогресс'**
  String get progressTitle;

  /// No description provided for @partStatusEarned.
  ///
  /// In ky, this message translates to:
  /// **'Алынды'**
  String get partStatusEarned;

  /// No description provided for @partStatusWaiting.
  ///
  /// In ky, this message translates to:
  /// **'Күтүүдө'**
  String get partStatusWaiting;

  /// No description provided for @partStatusFinal.
  ///
  /// In ky, this message translates to:
  /// **'Финал'**
  String get partStatusFinal;

  /// No description provided for @gamesResultsTitle.
  ///
  /// In ky, this message translates to:
  /// **'Оюндар жана жыйынтыктар'**
  String get gamesResultsTitle;

  /// No description provided for @reviewMistakes.
  ///
  /// In ky, this message translates to:
  /// **'Каталарды кайталоо'**
  String get reviewMistakes;

  /// No description provided for @mistakesScreenTitle.
  ///
  /// In ky, this message translates to:
  /// **'Кайталоо'**
  String get mistakesScreenTitle;

  /// No description provided for @mistakesIntro.
  ///
  /// In ky, this message translates to:
  /// **'Бир суроону жардамсыз эки жолу туура чечсеңиз, ал тизмеден чыгат.'**
  String get mistakesIntro;

  /// No description provided for @repeatChip.
  ///
  /// In ky, this message translates to:
  /// **'Кайталоо'**
  String get repeatChip;

  /// No description provided for @mistakesFooter.
  ///
  /// In ky, this message translates to:
  /// **'Бир раундда эң көп {n} суроо кайталанат.'**
  String mistakesFooter(int n);

  /// No description provided for @startReview.
  ///
  /// In ky, this message translates to:
  /// **'Кайталоону баштоо'**
  String get startReview;

  /// No description provided for @mistakeRemoved.
  ///
  /// In ky, this message translates to:
  /// **'{term} тизмеден чыкты'**
  String mistakeRemoved(String term);

  /// No description provided for @mistakeRemovedNote.
  ///
  /// In ky, this message translates to:
  /// **'{n}/{n} · Жардамсыз эки туура жооп'**
  String mistakeRemovedNote(int n);

  /// No description provided for @mistakesEmptyTitle.
  ///
  /// In ky, this message translates to:
  /// **'Каталар жок!'**
  String get mistakesEmptyTitle;

  /// No description provided for @mistakesEmptyBody.
  ///
  /// In ky, this message translates to:
  /// **'Үйрөнө бериңиз. Каталар болсо, алар бул жерде көрүнөт.'**
  String get mistakesEmptyBody;

  /// No description provided for @toGames.
  ///
  /// In ky, this message translates to:
  /// **'Оюндарга'**
  String get toGames;

  /// No description provided for @rewardTitle.
  ///
  /// In ky, this message translates to:
  /// **'Сыйлык'**
  String get rewardTitle;

  /// No description provided for @newPartTitle.
  ///
  /// In ky, this message translates to:
  /// **'Жаңы бөлүк!'**
  String get newPartTitle;

  /// No description provided for @rewardAllLevels.
  ///
  /// In ky, this message translates to:
  /// **'Үч деңгээл өтүлдү'**
  String get rewardAllLevels;

  /// No description provided for @graphicsTitle.
  ///
  /// In ky, this message translates to:
  /// **'Графика'**
  String get graphicsTitle;

  /// No description provided for @graphicsOfferTitle.
  ///
  /// In ky, this message translates to:
  /// **'Оюнду жылмакай кылалы'**
  String get graphicsOfferTitle;

  /// No description provided for @graphicsOfferBody.
  ///
  /// In ky, this message translates to:
  /// **'Ашыкча анимацияларды өчүрөбүз. Тапшырмалар, түстөр жана жардамдар калат.'**
  String get graphicsOfferBody;

  /// No description provided for @graphicsOfferNote.
  ///
  /// In ky, this message translates to:
  /// **'Каалаган убакта жөндөөлөрдөн өзгөртсө болот.'**
  String get graphicsOfferNote;

  /// No description provided for @graphicsEnable.
  ///
  /// In ky, this message translates to:
  /// **'Күйгүзүү'**
  String get graphicsEnable;

  /// No description provided for @graphicsNotNow.
  ///
  /// In ky, this message translates to:
  /// **'Азырынча эмес'**
  String get graphicsNotNow;

  /// No description provided for @graphicsEnabled.
  ///
  /// In ky, this message translates to:
  /// **'Күйгүзүлдү'**
  String get graphicsEnabled;

  /// No description provided for @backToGames.
  ///
  /// In ky, this message translates to:
  /// **'Оюндарга кайтуу'**
  String get backToGames;

  /// No description provided for @contentErrorTitle.
  ///
  /// In ky, this message translates to:
  /// **'Оюн убактылуу жеткиликсиз'**
  String get contentErrorTitle;

  /// No description provided for @contentErrorBody.
  ///
  /// In ky, this message translates to:
  /// **'Башка оюндар иштеп жатат. Каалаганыңызды тандаңыз.'**
  String get contentErrorBody;

  /// No description provided for @otherGames.
  ///
  /// In ky, this message translates to:
  /// **'Башка оюндар'**
  String get otherGames;

  /// No description provided for @resultsTitle.
  ///
  /// In ky, this message translates to:
  /// **'Жыйынтык'**
  String get resultsTitle;

  /// No description provided for @levelPassedTitle.
  ///
  /// In ky, this message translates to:
  /// **'Деңгээлден өттүңүз!'**
  String get levelPassedTitle;

  /// No description provided for @levelFailedTitle.
  ///
  /// In ky, this message translates to:
  /// **'Дагы бир аракет!'**
  String get levelFailedTitle;

  /// No description provided for @correctOfThreshold.
  ///
  /// In ky, this message translates to:
  /// **'{c}/{n} туура · Чек: {need}/{n}'**
  String correctOfThreshold(int c, int n, int need);

  /// No description provided for @rowAnswers.
  ///
  /// In ky, this message translates to:
  /// **'Жооптор үчүн'**
  String get rowAnswers;

  /// No description provided for @rowLevelBonus.
  ///
  /// In ky, this message translates to:
  /// **'Деңгээлдин бонусу'**
  String get rowLevelBonus;

  /// No description provided for @rowBalance.
  ///
  /// In ky, this message translates to:
  /// **'Баланс'**
  String get rowBalance;

  /// No description provided for @rowHints.
  ///
  /// In ky, this message translates to:
  /// **'Жардамга'**
  String get rowHints;

  /// No description provided for @nextLevelOpened.
  ///
  /// In ky, this message translates to:
  /// **'Кийинки деңгээл ачылды.'**
  String get nextLevelOpened;

  /// No description provided for @needCorrect.
  ///
  /// In ky, this message translates to:
  /// **'Өтүү үчүн {need} туура жооп керек.'**
  String needCorrect(int need);

  /// No description provided for @mistakesCard.
  ///
  /// In ky, this message translates to:
  /// **'Каталар'**
  String get mistakesCard;

  /// No description provided for @mistakesReturn.
  ///
  /// In ky, this message translates to:
  /// **'Кийинки раунддарда кайталанат.'**
  String get mistakesReturn;

  /// No description provided for @noMistakesShort.
  ///
  /// In ky, this message translates to:
  /// **'Ката жок'**
  String get noMistakesShort;

  /// No description provided for @bonusAlreadyTaken.
  ///
  /// In ky, this message translates to:
  /// **'Бонус мурда алынган. Кайра берилбейт.'**
  String get bonusAlreadyTaken;

  /// No description provided for @modeFamilyTree.
  ///
  /// In ky, this message translates to:
  /// **'Квиз'**
  String get modeFamilyTree;

  /// No description provided for @modeFamilyReverse.
  ///
  /// In ky, this message translates to:
  /// **'Тууганды тап'**
  String get modeFamilyReverse;

  /// No description provided for @modeFamilyBuild.
  ///
  /// In ky, this message translates to:
  /// **'Даракты чогулт'**
  String get modeFamilyBuild;

  /// No description provided for @modeHerdQuiz.
  ///
  /// In ky, this message translates to:
  /// **'Квиз'**
  String get modeHerdQuiz;

  /// No description provided for @modeHerdGrow.
  ///
  /// In ky, this message translates to:
  /// **'Жаныбарды өстүр'**
  String get modeHerdGrow;

  /// No description provided for @modeHerdScale.
  ///
  /// In ky, this message translates to:
  /// **'Жаш шкаласы'**
  String get modeHerdScale;

  /// No description provided for @modeSpeechMakal.
  ///
  /// In ky, this message translates to:
  /// **'Макал'**
  String get modeSpeechMakal;

  /// No description provided for @modeSpeechRiddle.
  ///
  /// In ky, this message translates to:
  /// **'Табышмак'**
  String get modeSpeechRiddle;

  /// No description provided for @modeSpeechAssemble.
  ///
  /// In ky, this message translates to:
  /// **'Макалды чогулт'**
  String get modeSpeechAssemble;

  /// No description provided for @modeSpeechLines.
  ///
  /// In ky, this message translates to:
  /// **'Саптуу табышмак'**
  String get modeSpeechLines;

  /// No description provided for @modeHorseSingle.
  ///
  /// In ky, this message translates to:
  /// **'Бирден'**
  String get modeHorseSingle;

  /// No description provided for @modeHorseHerd.
  ///
  /// In ky, this message translates to:
  /// **'Табун'**
  String get modeHorseHerd;

  /// No description provided for @modeHorseCatch.
  ///
  /// In ky, this message translates to:
  /// **'Жылкыны карма'**
  String get modeHorseCatch;

  /// No description provided for @modeTableSingle.
  ///
  /// In ky, this message translates to:
  /// **'Бирден'**
  String get modeTableSingle;

  /// No description provided for @modeTableDish.
  ///
  /// In ky, this message translates to:
  /// **'Бүтүн табак'**
  String get modeTableDish;

  /// No description provided for @modeTableGuest.
  ///
  /// In ky, this message translates to:
  /// **'Жаңы конок'**
  String get modeTableGuest;

  /// No description provided for @dailyHomeSubtitle.
  ///
  /// In ky, this message translates to:
  /// **'{n} суроо · {n}/{n} үчүн +{reward}'**
  String dailyHomeSubtitle(int n, int reward);

  /// No description provided for @dailyDoneToday.
  ///
  /// In ky, this message translates to:
  /// **'Бүгүн аткарылды'**
  String get dailyDoneToday;

  /// No description provided for @finalOpenSubtitle.
  ///
  /// In ky, this message translates to:
  /// **'{n} суроо · L3 · чек {pass}/{n}'**
  String finalOpenSubtitle(int n, int pass);

  /// No description provided for @finalLockedSubtitle.
  ///
  /// In ky, this message translates to:
  /// **'{total} бөлүк чогулт · {n}/{total}'**
  String finalLockedSubtitle(int total, int n);

  /// No description provided for @rewardFinalNote.
  ///
  /// In ky, this message translates to:
  /// **'Финал: {pass}/{n} кем эмес'**
  String rewardFinalNote(int pass, int n);

  /// No description provided for @rowPieces.
  ///
  /// In ky, this message translates to:
  /// **'Бөлүктөр үчүн'**
  String get rowPieces;

  /// No description provided for @rowPerfectDishes.
  ///
  /// In ky, this message translates to:
  /// **'Идеалдуу табак'**
  String get rowPerfectDishes;

  /// No description provided for @treeYouRu.
  ///
  /// In ky, this message translates to:
  /// **'ты'**
  String get treeYouRu;

  /// No description provided for @treeWhoRu.
  ///
  /// In ky, this message translates to:
  /// **'Кто?'**
  String get treeWhoRu;

  /// No description provided for @modeMakalRu.
  ///
  /// In ky, this message translates to:
  /// **'Пословица'**
  String get modeMakalRu;

  /// No description provided for @modeTabyshmakRu.
  ///
  /// In ky, this message translates to:
  /// **'Загадка'**
  String get modeTabyshmakRu;

  /// No description provided for @riddleLineN.
  ///
  /// In ky, this message translates to:
  /// **'{n}-сап'**
  String riddleLineN(int n);

  /// No description provided for @riddleLineLater.
  ///
  /// In ky, this message translates to:
  /// **'{n}-сап · күт'**
  String riddleLineLater(int n);

  /// No description provided for @riddleLinesNote.
  ///
  /// In ky, this message translates to:
  /// **'Ар {n} с сайын жаңы сап'**
  String riddleLinesNote(int n);

  /// No description provided for @pointsShort.
  ///
  /// In ky, this message translates to:
  /// **'{n} упай'**
  String pointsShort(int n);

  /// No description provided for @malchyQuestion.
  ///
  /// In ky, this message translates to:
  /// **'Бул кандай аталат?'**
  String get malchyQuestion;

  /// No description provided for @horseReturned.
  ///
  /// In ky, this message translates to:
  /// **'Кайтып келди · айып жок'**
  String get horseReturned;

  /// No description provided for @penRemoved.
  ///
  /// In ky, this message translates to:
  /// **'Кора алынды'**
  String get penRemoved;

  /// No description provided for @dragHintHorseShort.
  ///
  /// In ky, this message translates to:
  /// **'Жылкыны бас, анан кораны бас'**
  String get dragHintHorseShort;

  /// No description provided for @catchTitle.
  ///
  /// In ky, this message translates to:
  /// **'Адегенде жылкыны карма'**
  String get catchTitle;

  /// No description provided for @horseTitle.
  ///
  /// In ky, this message translates to:
  /// **'Туура кораны танда'**
  String get horseTitle;

  /// No description provided for @penSemantics.
  ///
  /// In ky, this message translates to:
  /// **'Кора {term} · {ru}'**
  String penSemantics(String term, String ru);

  /// No description provided for @horseSemantics.
  ///
  /// In ky, this message translates to:
  /// **'Жылкы {n}. Танда, анан кора.'**
  String horseSemantics(int n);

  /// No description provided for @herdCounts.
  ///
  /// In ky, this message translates to:
  /// **'Табун {h}/{hn} · Жылкы {i}/{n}'**
  String herdCounts(int h, int hn, int i, int n);

  /// No description provided for @penStatusHere.
  ///
  /// In ky, this message translates to:
  /// **'Бул жерге'**
  String get penStatusHere;

  /// No description provided for @penStatusRemoved.
  ///
  /// In ky, this message translates to:
  /// **'Жабык'**
  String get penStatusRemoved;

  /// No description provided for @penStatusAccepted.
  ///
  /// In ky, this message translates to:
  /// **'Кирди'**
  String get penStatusAccepted;

  /// No description provided for @penStatusRejected.
  ///
  /// In ky, this message translates to:
  /// **'Кирбеди'**
  String get penStatusRejected;

  /// No description provided for @penStatusCorrect.
  ///
  /// In ky, this message translates to:
  /// **'Туура кора'**
  String get penStatusCorrect;

  /// No description provided for @correctPen.
  ///
  /// In ky, this message translates to:
  /// **'Туура кора: {name}'**
  String correctPen(String name);

  /// No description provided for @gainPoints.
  ///
  /// In ky, this message translates to:
  /// **'+{n} упай'**
  String gainPoints(int n);

  /// No description provided for @herdSummary.
  ///
  /// In ky, this message translates to:
  /// **'Табун {i}/{n}'**
  String herdSummary(int i, int n);

  /// No description provided for @pieceReturned.
  ///
  /// In ky, this message translates to:
  /// **'Кайтып келди · айып жок'**
  String get pieceReturned;

  /// No description provided for @recipientRemoved.
  ///
  /// In ky, this message translates to:
  /// **'Бир тууган алынды'**
  String get recipientRemoved;

  /// No description provided for @dragHintTableShort.
  ///
  /// In ky, this message translates to:
  /// **'Устуканды бас, анан тууганды бас'**
  String get dragHintTableShort;

  /// No description provided for @guestNew.
  ///
  /// In ky, this message translates to:
  /// **'Жаңы: {name}'**
  String guestNew(String name);

  /// No description provided for @guestComing.
  ///
  /// In ky, this message translates to:
  /// **'Конок келет'**
  String get guestComing;

  /// No description provided for @dishCount.
  ///
  /// In ky, this message translates to:
  /// **'Табак {i}/{n}'**
  String dishCount(int i, int n);

  /// No description provided for @confirmShort.
  ///
  /// In ky, this message translates to:
  /// **'Ырастоо'**
  String get confirmShort;

  /// No description provided for @pieceSemantics.
  ///
  /// In ky, this message translates to:
  /// **'Устукан {n} · {name}'**
  String pieceSemantics(int n, String name);

  /// No description provided for @tableAnswer.
  ///
  /// In ky, this message translates to:
  /// **'Туура жооп: {piece} · {who}'**
  String tableAnswer(String piece, String who);

  /// No description provided for @dishFailedStatus.
  ///
  /// In ky, this message translates to:
  /// **'Табак өтпөдү · Урмат 0'**
  String get dishFailedStatus;

  /// No description provided for @dishPerfectStatus.
  ///
  /// In ky, this message translates to:
  /// **'Идеалдуу · +{bonus} · Урмат {respect}'**
  String dishPerfectStatus(int bonus, int respect);

  /// No description provided for @dishPlainStatus.
  ///
  /// In ky, this message translates to:
  /// **'Табак үчүн +0 · Урмат {respect}'**
  String dishPlainStatus(int respect);

  /// No description provided for @dishSummaryTitleN.
  ///
  /// In ky, this message translates to:
  /// **'Табак {i}/{n} · {ok}/{total}'**
  String dishSummaryTitleN(int i, int n, int ok, int total);

  /// No description provided for @pieceNotGiven.
  ///
  /// In ky, this message translates to:
  /// **'Табак өтпөдү *'**
  String get pieceNotGiven;

  /// No description provided for @nextDish.
  ///
  /// In ky, this message translates to:
  /// **'Кийинки табак'**
  String get nextDish;

  /// No description provided for @respectN.
  ///
  /// In ky, this message translates to:
  /// **'Урмат {n}'**
  String respectN(int n);

  /// No description provided for @waitingGuest.
  ///
  /// In ky, this message translates to:
  /// **'Күтөбүз'**
  String get waitingGuest;

  /// No description provided for @guestNewShort.
  ///
  /// In ky, this message translates to:
  /// **'Жаңы конок'**
  String get guestNewShort;

  /// No description provided for @guestWaitShort.
  ///
  /// In ky, this message translates to:
  /// **'Күтөбүз'**
  String get guestWaitShort;

  /// No description provided for @tableCentre.
  ///
  /// In ky, this message translates to:
  /// **'Тарат'**
  String get tableCentre;

  /// No description provided for @reassign.
  ///
  /// In ky, this message translates to:
  /// **'Кайра тарат'**
  String get reassign;

  /// No description provided for @exampleMark.
  ///
  /// In ky, this message translates to:
  /// **'Үлгү *'**
  String get exampleMark;

  /// No description provided for @assembleScalePrompt.
  ///
  /// In ky, this message translates to:
  /// **'Жаш боюнча иретте'**
  String get assembleScalePrompt;

  /// No description provided for @assembleScaleNote.
  ///
  /// In ky, this message translates to:
  /// **'Кичинеден чоңго'**
  String get assembleScaleNote;

  /// No description provided for @assembleProverbPrompt.
  ///
  /// In ky, this message translates to:
  /// **'Макалды чогулт'**
  String get assembleProverbPrompt;

  /// No description provided for @assembleInstruction.
  ///
  /// In ky, this message translates to:
  /// **'Плашка  /  орун, же сүйрө'**
  String get assembleInstruction;

  /// No description provided for @assembleInstructionCompact.
  ///
  /// In ky, this message translates to:
  /// **'Танда, анан орун. Үлгү *'**
  String get assembleInstructionCompact;

  /// No description provided for @assembleSlot.
  ///
  /// In ky, this message translates to:
  /// **'Орун {n} · {label}'**
  String assembleSlot(int n, String label);

  /// No description provided for @proverbSpeedNote.
  ///
  /// In ky, this message translates to:
  /// **'+{points} <{seconds} с'**
  String proverbSpeedNote(int points, int seconds);

  /// No description provided for @gainPointsSpeed.
  ///
  /// In ky, this message translates to:
  /// **'+{n} упай · тез +{speed}'**
  String gainPointsSpeed(int n, int speed);

  /// No description provided for @stepTitleDaily.
  ///
  /// In ky, this message translates to:
  /// **'Бүгүн'**
  String get stepTitleDaily;

  /// No description provided for @stepTitleExam.
  ///
  /// In ky, this message translates to:
  /// **'Финал'**
  String get stepTitleExam;

  /// No description provided for @stepSubtitle.
  ///
  /// In ky, this message translates to:
  /// **'{game} · L{level}'**
  String stepSubtitle(String game, int level);

  /// No description provided for @practicePrefix.
  ///
  /// In ky, this message translates to:
  /// **'Машыгуу'**
  String get practicePrefix;

  /// No description provided for @dailyGamesOne.
  ///
  /// In ky, this message translates to:
  /// **'{n} оюн · ар биринен 1 суроо'**
  String dailyGamesOne(int n);

  /// No description provided for @dailyStreakDays.
  ///
  /// In ky, this message translates to:
  /// **'{n} күн катары'**
  String dailyStreakDays(int n);

  /// No description provided for @dailyRewardRule.
  ///
  /// In ky, this message translates to:
  /// **'{n}/{n} үчүн +{reward} · күнүнө 1 жолу'**
  String dailyRewardRule(int n, int reward);

  /// No description provided for @dailyLocalDate.
  ///
  /// In ky, this message translates to:
  /// **'Жергиликтүү дата: {date}'**
  String dailyLocalDate(String date);

  /// No description provided for @dailyFirstRound.
  ///
  /// In ky, this message translates to:
  /// **'Биринчи раунд: жооптор үчүн упай'**
  String get dailyFirstRound;

  /// No description provided for @dailyPracticeRule.
  ///
  /// In ky, this message translates to:
  /// **'Кайталоо: упайсыз машыгуу'**
  String get dailyPracticeRule;

  /// No description provided for @dailyRewardHint.
  ///
  /// In ky, this message translates to:
  /// **'{n}/{n} кылсаң, сыйлык аласың'**
  String dailyRewardHint(int n);

  /// No description provided for @dailyRewardTaken.
  ///
  /// In ky, this message translates to:
  /// **'Сыйлык алынды'**
  String get dailyRewardTaken;

  /// No description provided for @dailyStreakSaved.
  ///
  /// In ky, this message translates to:
  /// **'{n} күн катары · упай сакталды'**
  String dailyStreakSaved(int n);

  /// No description provided for @dailyStreakPractice.
  ///
  /// In ky, this message translates to:
  /// **'{n} күн катары · машыгуу'**
  String dailyStreakPractice(int n);

  /// No description provided for @repeatButton.
  ///
  /// In ky, this message translates to:
  /// **'Кайталоо'**
  String get repeatButton;

  /// No description provided for @scoreThreshold.
  ///
  /// In ky, this message translates to:
  /// **'{c}/{n} · Чек {need}/{n}'**
  String scoreThreshold(int c, int n, int need);

  /// No description provided for @rowBonus.
  ///
  /// In ky, this message translates to:
  /// **'Бонус'**
  String get rowBonus;

  /// No description provided for @noMistakesPraise.
  ///
  /// In ky, this message translates to:
  /// **'Мыкты иш!'**
  String get noMistakesPraise;

  /// No description provided for @examLanding.
  ///
  /// In ky, this message translates to:
  /// **'{n} суроо · L{level} · жардам жок'**
  String examLanding(int n, int level);

  /// No description provided for @examLockedTitle.
  ///
  /// In ky, this message translates to:
  /// **'{n} бөлүк чогулт'**
  String examLockedTitle(int n);

  /// No description provided for @examLockedBody.
  ///
  /// In ky, this message translates to:
  /// **'Бардык {games} оюндан {levels} деңгээлди өт.'**
  String examLockedBody(int games, int levels);

  /// No description provided for @examOpenTitle.
  ///
  /// In ky, this message translates to:
  /// **'Түндүккө жол ачык'**
  String get examOpenTitle;

  /// No description provided for @examOpenThreshold.
  ///
  /// In ky, this message translates to:
  /// **'Өтүү чеги: {pass}/{n}'**
  String examOpenThreshold(int pass, int n);

  /// No description provided for @examStart.
  ///
  /// In ky, this message translates to:
  /// **'Финалды баштоо'**
  String get examStart;

  /// No description provided for @examPassedTitle.
  ///
  /// In ky, this message translates to:
  /// **'Сынактан өттүңүз!'**
  String get examPassedTitle;

  /// No description provided for @examFailedTitle.
  ///
  /// In ky, this message translates to:
  /// **'Дагы бир аракет!'**
  String get examFailedTitle;

  /// No description provided for @newPartLine.
  ///
  /// In ky, this message translates to:
  /// **'Жаңы бөлүк: {part}'**
  String newPartLine(String part);

  /// No description provided for @seeReward.
  ///
  /// In ky, this message translates to:
  /// **'Сыйлыкты көр'**
  String get seeReward;
}

class _L10nDelegate extends LocalizationsDelegate<L10n> {
  const _L10nDelegate();

  @override
  Future<L10n> load(Locale locale) {
    return SynchronousFuture<L10n>(lookupL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ky', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_L10nDelegate old) => false;
}

L10n lookupL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ky':
      return L10nKy();
    case 'ru':
      return L10nRu();
  }

  throw FlutterError(
    'L10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
