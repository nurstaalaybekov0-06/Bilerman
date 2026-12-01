// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kirghiz Kyrgyz (`ky`).
class L10nKy extends L10n {
  L10nKy([String locale = 'ky']) : super(locale);

  @override
  String get appTitle => 'Билерман';

  @override
  String get splashTagline => 'Билим — боз үйүңдүн негизи';

  @override
  String get welcomeTitle => 'Кош келиңиз!';

  @override
  String get welcomeSubtitle => 'Бүгүн эмнени үйрөнөбүз?';

  @override
  String get nameLabel => 'Атыңыз';

  @override
  String get avatarLabel => 'Аватар тандаңыз';

  @override
  String get languageLabel => 'Тил / Язык';

  @override
  String get langKy => 'Кыргызча';

  @override
  String get langRu => 'Русский';

  @override
  String get start => 'Баштоо';

  @override
  String get back => 'Артка';

  @override
  String greeting(String name) {
    return 'Салам, $name!';
  }

  @override
  String get greetingSubtitle => 'Бүгүн үйрөнөбүз';

  @override
  String balanceSemantics(int n) {
    return 'Баланс: $n чүкө';
  }

  @override
  String get chukoLabel => 'Чүкө';

  @override
  String get yurtCardTitle => 'Боз үйүң';

  @override
  String get gameUnavailable => 'Оюн убактылуу жеткиликсиз';

  @override
  String get ok => 'Макул';

  @override
  String get gameTuugandar => 'Туугандар';

  @override
  String get gameTuugandarSubtitle => 'Туугандык терминдер';

  @override
  String get gameJylkychy => 'Жылкычы';

  @override
  String get gameJylkychySubtitle => 'Жылкынын түстөрү';

  @override
  String get gameMalchy => 'Малчы';

  @override
  String get gameMalchySubtitle => 'Малдын жаш курагы';

  @override
  String get gameChechen => 'Чечен';

  @override
  String get gameChechenSubtitle => 'Макал жана табышмак';

  @override
  String get gameDastorkon => 'Дасторкон';

  @override
  String get gameDastorkonSubtitle => 'Устукан салты';

  @override
  String levelN(int n) {
    return '$n-деңгээл';
  }

  @override
  String get hint => 'Кеңеш';

  @override
  String hintSemantics(int price) {
    return 'Кеңеш, баасы $price упай';
  }

  @override
  String get hintUsed => 'Жардам колдонулду';

  @override
  String streak(int n) {
    return 'Катар $n';
  }

  @override
  String multiplier(String value) {
    return '×$value';
  }

  @override
  String get correctTitle => 'Туура!';

  @override
  String get wrongTitle => 'Туура эмес';

  @override
  String get timeoutTitle => 'Убакыт бүттү';

  @override
  String correctAnswer(String answer) {
    return 'Туура жооп: $answer';
  }

  @override
  String get treeYou => 'Сен';

  @override
  String get treeWho => 'Ким?';

  @override
  String newPart(String part) {
    return 'Жаңы бөлүк: $part!';
  }

  @override
  String get toHome => 'Башкы бетке';

  @override
  String get playAgain => 'Дагы бир жолу';

  @override
  String get tabHome => 'Башкы бет';

  @override
  String get tabProfile => 'Профиль';

  @override
  String get partKerege => 'Кереге';

  @override
  String get partKeregeDesc => 'Кереге';

  @override
  String get partUuk => 'Уук';

  @override
  String get partUukDesc => 'Уук';

  @override
  String get partEshik => 'Эшик';

  @override
  String get partEshikDesc => 'Эшик';

  @override
  String get partTuurduk => 'Туурдук';

  @override
  String get partTuurdukDesc => 'Туурдук';

  @override
  String get partChiy => 'Чий';

  @override
  String get partChiyDesc => 'Чий';

  @override
  String get partTunduk => 'Түндүк';

  @override
  String get partTundukDesc => 'Түндүк';

  @override
  String get settingsTitle => 'Жөндөөлөр';

  @override
  String get soundTitle => 'Үн';

  @override
  String get hapticsTitle => 'Дирилдөө';

  @override
  String get simpleGraphicsTitle => 'Жөнөкөй графика';

  @override
  String get simpleGraphicsSubtitle => 'Оюндагы ашыкча анимациялар өчөт.';

  @override
  String get resetTitle => 'Прогрессти тазалоо';

  @override
  String get resetSubtitle => 'Деңгээлдер, боз үй, каталар жана упайлар тазаланат.';

  @override
  String get resetConfirmTitle => 'Прогрессти тазалайсызбы?';

  @override
  String get resetConfirmBody => 'Бардык деңгээлдер, боз үйдүн бөлүктөрү, каталар жана упайлар нөлгө түшөт.';

  @override
  String get resetConfirm => 'Ооба, тазалоо';

  @override
  String get resetDone => 'Прогресс тазаланды';

  @override
  String get cancel => 'Жок, калтыруу';

  @override
  String get save => 'Сактоо';

  @override
  String get exitRoundTitle => 'Раунддан чыгасызбы?';

  @override
  String get exitRoundBody => 'Алынган упайлар жана төлөнгөн жардамдар сакталат. Деңгээлдин бонусу берилбейт.';

  @override
  String get exitRound => 'Чыгуу';

  @override
  String get stay => 'Калуу';

  @override
  String get avatarHorse => 'Жылкы';

  @override
  String get avatarSheep => 'Кой';

  @override
  String get avatarYurt => 'Боз үй';

  @override
  String get avatarBowl => 'Чыны';

  @override
  String get avatarStar => 'Жылдыз';

  @override
  String get loading => 'Жүктөлүүдө…';

  @override
  String get levelNoContent => 'Мазмун жетишсиз';

  @override
  String get modeMakal => 'Макал';

  @override
  String get modeTabyshmak => 'Табышмак';

  @override
  String get saveFailed => 'Жооп сакталган жок. Телефондо орун бар экенин текшериңиз.';

  @override
  String get loadFailed => 'Колдонмонун файлдары бузулган. Колдонмону кайра орнотуңуз.';

  @override
  String dishBonus(int n) {
    return 'Табак толук туура: +$n';
  }

  @override
  String get dishFailed => 'Коноктор капа болушту — табак өтпөй калды.';

  @override
  String get horseNotPlaced => 'Үлгүрбөдүң';

  @override
  String get dailyTitle => 'Күн тапшырмасы';

  @override
  String get dailyDone => 'Бүгүнкү тапшырма аткарылды. Эртең кел!';

  @override
  String get examTitle => 'Финал';

  @override
  String get examNoContent => 'Сынакка 3-деңгээлдин тапшырмалары жетишсиз';

  @override
  String get continueRun => 'Улантуу';

  @override
  String get personMale => 'Эркек киши';

  @override
  String get personFemale => 'Аял киши';

  @override
  String get findHint => 'Тууганды бас, анан «Текшерүү»';

  @override
  String get roleMale => 'Сен — уул';

  @override
  String get roleFemale => 'Сен — кыз';

  @override
  String get checkButton => 'Текшерүү';

  @override
  String get buildTreeHint => 'Терминдерди даракка сүйрөп кой же басып кой';

  @override
  String get catchFirst => 'Адегенде басып карма';

  @override
  String guestArrived(String name) {
    return 'Конок келди: $name';
  }

  @override
  String get perfPrompt => 'Оюн жай иштеп жатат. Жөнөкөй графиканы күйгүзөсүңбү?';

  @override
  String get perfPromptAction => 'Күйгүзүү';

  @override
  String findPrompt(String term) {
    return 'Даракта «$term» кайсы?';
  }

  @override
  String get welcomeNote => 'Каттоо талап кылынбайт. Профиль ушул түзмөктө сакталат.';

  @override
  String get nameError => 'Атыңызды жазыңыз';

  @override
  String get avatarTitle => 'Аватар';

  @override
  String gamesHeader(int n) {
    return 'Оюндар · $n оюн';
  }

  @override
  String levelsProgress(int passed, int total) {
    return 'Деңгээлдер: $passed/$total';
  }

  @override
  String partsOf(int n, int total) {
    return '$n / $total бөлүк';
  }

  @override
  String partsCollected(int n, int total) {
    return '$n / $total бөлүк чогулду';
  }

  @override
  String get yurtNoteEmpty => 'Алгачкы бөлүккө жол ач!';

  @override
  String get yurtNoteEach => 'Ар бир оюн — жаңы бөлүк';

  @override
  String get yurtNoteFinal => 'Түндүк — финал үчүн гана';

  @override
  String get yurtNoteComplete => 'Боз үйүң чогулду!';

  @override
  String get tabProgress => 'Прогресс';

  @override
  String get tabSettings => 'Жөндөөлөр';

  @override
  String seriesCount(int n) {
    return '$n катары';
  }

  @override
  String hintReasonLow(int price) {
    return '$price упай керек';
  }

  @override
  String hintReasonLimit(int limit) {
    return '$limit/$limit · Чекке жетти';
  }

  @override
  String get hintReasonOption => 'Бир туура эмес жооп алынды';

  @override
  String get hintSelectFirst => 'Адегенде танда';

  @override
  String get hintsForbidden => 'Жардам жок';

  @override
  String get chooseAnswer => 'Жоопту тандаңыз';

  @override
  String repeatProgress(int done, int total) {
    return 'Кайталоо · $done/$total жардамсыз';
  }

  @override
  String progressRepeat(int i, int n) {
    return '$i/$n · Кайталоо';
  }

  @override
  String progressCount(int i, int n) {
    return '$i/$n';
  }

  @override
  String timerSemantics(int n) {
    return 'Калды $n секунд';
  }

  @override
  String secondsShort(int n) {
    return '$n с';
  }

  @override
  String speedBonusOpen(int n) {
    return 'Тез +$n';
  }

  @override
  String speedBonusClosed(int n) {
    return '+$n жок';
  }

  @override
  String get correctShort => 'Туура';

  @override
  String get wrongShort => 'Туура эмес';

  @override
  String get answerRemoved => 'Алынды';

  @override
  String get expertNote => 'Үлгү · эксперт текшерет';

  @override
  String get expertNoteSentence => 'Үлгү — эксперт текшерет.';

  @override
  String gainAnswer(int n) {
    return 'Жооп +$n';
  }

  @override
  String gainSpeed(int n) {
    return 'тез +$n';
  }

  @override
  String get streakReset => 'Комбо нөлгө түштү';

  @override
  String get nextButton => 'Кийинки';

  @override
  String get roleTitle => 'Раунддагы ролуң';

  @override
  String get roleGirl => 'Кыз';

  @override
  String get roleBoy => 'Уул';

  @override
  String get roleSelected => 'Тандалды';

  @override
  String get roleChoose => 'Танда';

  @override
  String firstPassBonus(int a, int b, int c) {
    return 'Биринчи өтүү: +$a / +$b / +$c';
  }

  @override
  String get passPreviousLevel => 'Адегенде мурунку деңгээлди өт';

  @override
  String modeRoundInfo(int n, int need) {
    return '$n тапшырма · $need/$n';
  }

  @override
  String levelButtonSemantics(int n, String state) {
    return '$n-деңгээл, $state';
  }

  @override
  String get levelStatePassed => 'өтүлдү';

  @override
  String get levelStateOpen => 'ачык';

  @override
  String get levelStateLocked => 'жабык';

  @override
  String get profileTitle => 'Профиль';

  @override
  String get profileMotto => 'Билимге бир кадам';

  @override
  String get editProfile => 'Профилди өзгөртүү';

  @override
  String get profileLocal => 'Профиль ушул түзмөктө гана. Каттоо талап кылынбайт.';

  @override
  String get progressTitle => 'Прогресс';

  @override
  String get partStatusEarned => 'Алынды';

  @override
  String get partStatusWaiting => 'Күтүүдө';

  @override
  String get partStatusFinal => 'Финал';

  @override
  String get gamesResultsTitle => 'Оюндар жана жыйынтыктар';

  @override
  String get reviewMistakes => 'Каталарды кайталоо';

  @override
  String get mistakesScreenTitle => 'Кайталоо';

  @override
  String get mistakesIntro => 'Бир суроону жардамсыз эки жолу туура чечсеңиз, ал тизмеден чыгат.';

  @override
  String get repeatChip => 'Кайталоо';

  @override
  String mistakesFooter(int n) {
    return 'Бир раундда эң көп $n суроо кайталанат.';
  }

  @override
  String get startReview => 'Кайталоону баштоо';

  @override
  String mistakeRemoved(String term) {
    return '$term тизмеден чыкты';
  }

  @override
  String mistakeRemovedNote(int n) {
    return '$n/$n · Жардамсыз эки туура жооп';
  }

  @override
  String get mistakesEmptyTitle => 'Каталар жок!';

  @override
  String get mistakesEmptyBody => 'Үйрөнө бериңиз. Каталар болсо, алар бул жерде көрүнөт.';

  @override
  String get toGames => 'Оюндарга';

  @override
  String get rewardTitle => 'Сыйлык';

  @override
  String get newPartTitle => 'Жаңы бөлүк!';

  @override
  String get rewardAllLevels => 'Үч деңгээл өтүлдү';

  @override
  String get graphicsTitle => 'Графика';

  @override
  String get graphicsOfferTitle => 'Оюнду жылмакай кылалы';

  @override
  String get graphicsOfferBody => 'Ашыкча анимацияларды өчүрөбүз. Тапшырмалар, түстөр жана жардамдар калат.';

  @override
  String get graphicsOfferNote => 'Каалаган убакта жөндөөлөрдөн өзгөртсө болот.';

  @override
  String get graphicsEnable => 'Күйгүзүү';

  @override
  String get graphicsNotNow => 'Азырынча эмес';

  @override
  String get graphicsEnabled => 'Күйгүзүлдү';

  @override
  String get backToGames => 'Оюндарга кайтуу';

  @override
  String get contentErrorTitle => 'Оюн убактылуу жеткиликсиз';

  @override
  String get contentErrorBody => 'Башка оюндар иштеп жатат. Каалаганыңызды тандаңыз.';

  @override
  String get otherGames => 'Башка оюндар';

  @override
  String get resultsTitle => 'Жыйынтык';

  @override
  String get levelPassedTitle => 'Деңгээлден өттүңүз!';

  @override
  String get levelFailedTitle => 'Дагы бир аракет!';

  @override
  String correctOfThreshold(int c, int n, int need) {
    return '$c/$n туура · Чек: $need/$n';
  }

  @override
  String get rowAnswers => 'Жооптор үчүн';

  @override
  String get rowLevelBonus => 'Деңгээлдин бонусу';

  @override
  String get rowBalance => 'Баланс';

  @override
  String get rowHints => 'Жардамга';

  @override
  String get nextLevelOpened => 'Кийинки деңгээл ачылды.';

  @override
  String needCorrect(int need) {
    return 'Өтүү үчүн $need туура жооп керек.';
  }

  @override
  String get mistakesCard => 'Каталар';

  @override
  String get mistakesReturn => 'Кийинки раунддарда кайталанат.';

  @override
  String get noMistakesShort => 'Ката жок';

  @override
  String get bonusAlreadyTaken => 'Бонус мурда алынган. Кайра берилбейт.';

  @override
  String get modeFamilyTree => 'Квиз';

  @override
  String get modeFamilyReverse => 'Тууганды тап';

  @override
  String get modeFamilyBuild => 'Даракты чогулт';

  @override
  String get modeHerdQuiz => 'Квиз';

  @override
  String get modeHerdGrow => 'Жаныбарды өстүр';

  @override
  String get modeHerdScale => 'Жаш шкаласы';

  @override
  String get modeSpeechMakal => 'Макал';

  @override
  String get modeSpeechRiddle => 'Табышмак';

  @override
  String get modeSpeechAssemble => 'Макалды чогулт';

  @override
  String get modeSpeechLines => 'Саптуу табышмак';

  @override
  String get modeHorseSingle => 'Бирден';

  @override
  String get modeHorseHerd => 'Табун';

  @override
  String get modeHorseCatch => 'Жылкыны карма';

  @override
  String get modeTableSingle => 'Бирден';

  @override
  String get modeTableDish => 'Бүтүн табак';

  @override
  String get modeTableGuest => 'Жаңы конок';

  @override
  String dailyHomeSubtitle(int n, int reward) {
    return '$n суроо · $n/$n үчүн +$reward';
  }

  @override
  String get dailyDoneToday => 'Бүгүн аткарылды';

  @override
  String finalOpenSubtitle(int n, int pass) {
    return '$n суроо · L3 · чек $pass/$n';
  }

  @override
  String finalLockedSubtitle(int total, int n) {
    return '$total бөлүк чогулт · $n/$total';
  }

  @override
  String rewardFinalNote(int pass, int n) {
    return 'Финал: $pass/$n кем эмес';
  }

  @override
  String get rowPieces => 'Бөлүктөр үчүн';

  @override
  String get rowPerfectDishes => 'Идеалдуу табак';

  @override
  String get treeYouRu => 'ты';

  @override
  String get treeWhoRu => 'Кто?';

  @override
  String get modeMakalRu => 'Пословица';

  @override
  String get modeTabyshmakRu => 'Загадка';

  @override
  String riddleLineN(int n) {
    return '$n-сап';
  }

  @override
  String riddleLineLater(int n) {
    return '$n-сап · күт';
  }

  @override
  String riddleLinesNote(int n) {
    return 'Ар $n с сайын жаңы сап';
  }

  @override
  String pointsShort(int n) {
    return '$n упай';
  }

  @override
  String get malchyQuestion => 'Бул кандай аталат?';

  @override
  String get horseReturned => 'Кайтып келди · айып жок';

  @override
  String get penRemoved => 'Кора алынды';

  @override
  String get dragHintHorseShort => 'Жылкыны бас, анан кораны бас';

  @override
  String get catchTitle => 'Адегенде жылкыны карма';

  @override
  String get horseTitle => 'Туура кораны танда';

  @override
  String penSemantics(String term, String ru) {
    return 'Кора $term · $ru';
  }

  @override
  String horseSemantics(int n) {
    return 'Жылкы $n. Танда, анан кора.';
  }

  @override
  String herdCounts(int h, int hn, int i, int n) {
    return 'Табун $h/$hn · Жылкы $i/$n';
  }

  @override
  String get penStatusHere => 'Бул жерге';

  @override
  String get penStatusRemoved => 'Жабык';

  @override
  String get penStatusAccepted => 'Кирди';

  @override
  String get penStatusRejected => 'Кирбеди';

  @override
  String get penStatusCorrect => 'Туура кора';

  @override
  String correctPen(String name) {
    return 'Туура кора: $name';
  }

  @override
  String gainPoints(int n) {
    return '+$n упай';
  }

  @override
  String herdSummary(int i, int n) {
    return 'Табун $i/$n';
  }

  @override
  String get pieceReturned => 'Кайтып келди · айып жок';

  @override
  String get recipientRemoved => 'Бир тууган алынды';

  @override
  String get dragHintTableShort => 'Устуканды бас, анан тууганды бас';

  @override
  String guestNew(String name) {
    return 'Жаңы: $name';
  }

  @override
  String get guestComing => 'Конок келет';

  @override
  String dishCount(int i, int n) {
    return 'Табак $i/$n';
  }

  @override
  String get confirmShort => 'Ырастоо';

  @override
  String pieceSemantics(int n, String name) {
    return 'Устукан $n · $name';
  }

  @override
  String tableAnswer(String piece, String who) {
    return 'Туура жооп: $piece · $who';
  }

  @override
  String get dishFailedStatus => 'Табак өтпөдү · Урмат 0';

  @override
  String dishPerfectStatus(int bonus, int respect) {
    return 'Идеалдуу · +$bonus · Урмат $respect';
  }

  @override
  String dishPlainStatus(int respect) {
    return 'Табак үчүн +0 · Урмат $respect';
  }

  @override
  String dishSummaryTitleN(int i, int n, int ok, int total) {
    return 'Табак $i/$n · $ok/$total';
  }

  @override
  String get pieceNotGiven => 'Табак өтпөдү *';

  @override
  String get nextDish => 'Кийинки табак';

  @override
  String respectN(int n) {
    return 'Урмат $n';
  }

  @override
  String get waitingGuest => 'Күтөбүз';

  @override
  String get guestNewShort => 'Жаңы конок';

  @override
  String get guestWaitShort => 'Күтөбүз';

  @override
  String get tableCentre => 'Тарат';

  @override
  String get reassign => 'Кайра тарат';

  @override
  String get exampleMark => 'Үлгү *';

  @override
  String get assembleScalePrompt => 'Жаш боюнча иретте';

  @override
  String get assembleScaleNote => 'Кичинеден чоңго';

  @override
  String get assembleProverbPrompt => 'Макалды чогулт';

  @override
  String get assembleInstruction => 'Плашка  /  орун, же сүйрө';

  @override
  String get assembleInstructionCompact => 'Танда, анан орун. Үлгү *';

  @override
  String assembleSlot(int n, String label) {
    return 'Орун $n · $label';
  }

  @override
  String proverbSpeedNote(int points, int seconds) {
    return '+$points <$seconds с';
  }

  @override
  String gainPointsSpeed(int n, int speed) {
    return '+$n упай · тез +$speed';
  }

  @override
  String get stepTitleDaily => 'Бүгүн';

  @override
  String get stepTitleExam => 'Финал';

  @override
  String stepSubtitle(String game, int level) {
    return '$game · L$level';
  }

  @override
  String get practicePrefix => 'Машыгуу';

  @override
  String dailyGamesOne(int n) {
    return '$n оюн · ар биринен 1 суроо';
  }

  @override
  String dailyStreakDays(int n) {
    return '$n күн катары';
  }

  @override
  String dailyRewardRule(int n, int reward) {
    return '$n/$n үчүн +$reward · күнүнө 1 жолу';
  }

  @override
  String dailyLocalDate(String date) {
    return 'Жергиликтүү дата: $date';
  }

  @override
  String get dailyFirstRound => 'Биринчи раунд: жооптор үчүн упай';

  @override
  String get dailyPracticeRule => 'Кайталоо: упайсыз машыгуу';

  @override
  String dailyRewardHint(int n) {
    return '$n/$n кылсаң, сыйлык аласың';
  }

  @override
  String get dailyRewardTaken => 'Сыйлык алынды';

  @override
  String dailyStreakSaved(int n) {
    return '$n күн катары · упай сакталды';
  }

  @override
  String dailyStreakPractice(int n) {
    return '$n күн катары · машыгуу';
  }

  @override
  String get repeatButton => 'Кайталоо';

  @override
  String scoreThreshold(int c, int n, int need) {
    return '$c/$n · Чек $need/$n';
  }

  @override
  String get rowBonus => 'Бонус';

  @override
  String get noMistakesPraise => 'Мыкты иш!';

  @override
  String examLanding(int n, int level) {
    return '$n суроо · L$level · жардам жок';
  }

  @override
  String examLockedTitle(int n) {
    return '$n бөлүк чогулт';
  }

  @override
  String examLockedBody(int games, int levels) {
    return 'Бардык $games оюндан $levels деңгээлди өт.';
  }

  @override
  String get examOpenTitle => 'Түндүккө жол ачык';

  @override
  String examOpenThreshold(int pass, int n) {
    return 'Өтүү чеги: $pass/$n';
  }

  @override
  String get examStart => 'Финалды баштоо';

  @override
  String get examPassedTitle => 'Сынактан өттүңүз!';

  @override
  String get examFailedTitle => 'Дагы бир аракет!';

  @override
  String newPartLine(String part) {
    return 'Жаңы бөлүк: $part';
  }

  @override
  String get seeReward => 'Сыйлыкты көр';
}
