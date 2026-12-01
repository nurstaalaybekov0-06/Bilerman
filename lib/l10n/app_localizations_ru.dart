// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class L10nRu extends L10n {
  L10nRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Билерман';

  @override
  String get splashTagline => 'Знания — основа твоей юрты';

  @override
  String get welcomeTitle => 'Добро пожаловать!';

  @override
  String get welcomeSubtitle => 'Что изучим сегодня?';

  @override
  String get nameLabel => 'Ваше имя';

  @override
  String get avatarLabel => 'Выберите аватар';

  @override
  String get languageLabel => 'Тил / Язык';

  @override
  String get langKy => 'Кыргызча';

  @override
  String get langRu => 'Русский';

  @override
  String get start => 'Начать';

  @override
  String get back => 'Назад';

  @override
  String greeting(String name) {
    return 'Салам, $name!';
  }

  @override
  String get greetingSubtitle => 'Учимся сегодня';

  @override
  String balanceSemantics(int n) {
    return 'Баланс: $n чүкө';
  }

  @override
  String get chukoLabel => 'Чүкө';

  @override
  String get yurtCardTitle => 'Твоя юрта';

  @override
  String get gameUnavailable => 'Игра временно недоступна';

  @override
  String get ok => 'Понятно';

  @override
  String get gameTuugandar => 'Туугандар';

  @override
  String get gameTuugandarSubtitle => 'Термины родства';

  @override
  String get gameJylkychy => 'Жылкычы';

  @override
  String get gameJylkychySubtitle => 'Масти лошадей';

  @override
  String get gameMalchy => 'Малчы';

  @override
  String get gameMalchySubtitle => 'Скот по возрасту';

  @override
  String get gameChechen => 'Чечен';

  @override
  String get gameChechenSubtitle => 'Пословицы и загадки';

  @override
  String get gameDastorkon => 'Дасторкон';

  @override
  String get gameDastorkonSubtitle => 'Традиция устукана';

  @override
  String levelN(int n) {
    return 'Уровень $n';
  }

  @override
  String get hint => 'Подсказка';

  @override
  String hintSemantics(int price) {
    return 'Подсказка, цена $price очков';
  }

  @override
  String get hintUsed => 'Подсказка использована';

  @override
  String streak(int n) {
    return 'Серия $n';
  }

  @override
  String multiplier(String value) {
    return '×$value';
  }

  @override
  String get correctTitle => 'Верно!';

  @override
  String get wrongTitle => 'Неверно';

  @override
  String get timeoutTitle => 'Время вышло';

  @override
  String correctAnswer(String answer) {
    return 'Верный ответ: $answer';
  }

  @override
  String get treeYou => 'Сен';

  @override
  String get treeWho => 'Ким?';

  @override
  String newPart(String part) {
    return 'Новая часть юрты: $part!';
  }

  @override
  String get toHome => 'На главную';

  @override
  String get playAgain => 'Ещё раз';

  @override
  String get tabHome => 'Главная';

  @override
  String get tabProfile => 'Профиль';

  @override
  String get partKerege => 'Кереге';

  @override
  String get partKeregeDesc => 'решётчатые стены';

  @override
  String get partUuk => 'Уук';

  @override
  String get partUukDesc => 'жерди купола';

  @override
  String get partEshik => 'Эшик';

  @override
  String get partEshikDesc => 'дверь';

  @override
  String get partTuurduk => 'Туурдук';

  @override
  String get partTuurdukDesc => 'войлочное покрытие стен';

  @override
  String get partChiy => 'Чий';

  @override
  String get partChiyDesc => 'циновка из чия';

  @override
  String get partTunduk => 'Түндүк';

  @override
  String get partTundukDesc => 'венец купола';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get soundTitle => 'Звук';

  @override
  String get hapticsTitle => 'Вибрация';

  @override
  String get simpleGraphicsTitle => 'Упрощённая графика';

  @override
  String get simpleGraphicsSubtitle => 'Необязательные анимации игры отключаются.';

  @override
  String get resetTitle => 'Сбросить прогресс';

  @override
  String get resetSubtitle => 'Уровни, юрта, ошибки и баланс очков будут обнулены.';

  @override
  String get resetConfirmTitle => 'Сбросить прогресс?';

  @override
  String get resetConfirmBody => 'Все уровни, части юрты, ошибки и баланс очков будут обнулены.';

  @override
  String get resetConfirm => 'Сбросить прогресс';

  @override
  String get resetDone => 'Прогресс сброшен';

  @override
  String get cancel => 'Отмена';

  @override
  String get save => 'Сохранить';

  @override
  String get exitRoundTitle => 'Выйти из раунда?';

  @override
  String get exitRoundBody => 'Набранные очки и оплаченные подсказки сохранятся. Бонус уровня не начислится.';

  @override
  String get exitRound => 'Выйти';

  @override
  String get stay => 'Продолжить';

  @override
  String get avatarHorse => 'Лошадь';

  @override
  String get avatarSheep => 'Овца';

  @override
  String get avatarYurt => 'Юрта';

  @override
  String get avatarBowl => 'Пиала';

  @override
  String get avatarStar => 'Звезда';

  @override
  String get loading => 'Загрузка…';

  @override
  String get levelNoContent => 'Недостаточно заданий';

  @override
  String get modeMakal => 'Макал';

  @override
  String get modeTabyshmak => 'Табышмак';

  @override
  String get saveFailed => 'Ответ не сохранился. Проверьте, есть ли место на телефоне.';

  @override
  String get loadFailed => 'Файлы приложения повреждены. Переустановите приложение.';

  @override
  String dishBonus(int n) {
    return 'Блюдо роздано верно: +$n';
  }

  @override
  String get dishFailed => 'Гости обиделись — блюдо не засчитано.';

  @override
  String get horseNotPlaced => 'Не успел';

  @override
  String get dailyTitle => 'Задание дня';

  @override
  String get dailyDone => 'Задание на сегодня выполнено. Возвращайся завтра!';

  @override
  String get examTitle => 'Финальное испытание';

  @override
  String get examNoContent => 'Для испытания не хватает заданий 3-го уровня';

  @override
  String get continueRun => 'Продолжить';

  @override
  String get personMale => 'Мужчина';

  @override
  String get personFemale => 'Женщина';

  @override
  String get findHint => 'Выбери человека, затем «Проверить»';

  @override
  String get roleMale => 'Ты — парень';

  @override
  String get roleFemale => 'Ты — девушка';

  @override
  String get checkButton => 'Проверить';

  @override
  String get buildTreeHint => 'Перетащи термины на места на дереве или поставь тапом';

  @override
  String get catchFirst => 'Сначала поймай касанием';

  @override
  String guestArrived(String name) {
    return 'Пришёл гость: $name';
  }

  @override
  String get perfPrompt => 'Игра идёт рывками. Включить упрощённую графику?';

  @override
  String get perfPromptAction => 'Включить';

  @override
  String findPrompt(String term) {
    return 'Где на дереве «$term»?';
  }

  @override
  String get welcomeNote => 'Регистрация не нужна. Профиль хранится на этом устройстве.';

  @override
  String get nameError => 'Введите имя';

  @override
  String get avatarTitle => 'Аватар';

  @override
  String gamesHeader(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n игры',
      many: '$n игр',
      few: '$n игры',
      one: '$n игра',
    );
    return 'Игры · $_temp0';
  }

  @override
  String levelsProgress(int passed, int total) {
    return 'Уровни: $passed из $total';
  }

  @override
  String partsOf(int n, int total) {
    return '$n / $total частей';
  }

  @override
  String partsCollected(int n, int total) {
    return 'Собрано $n из $total частей';
  }

  @override
  String get yurtNoteEmpty => 'Начни собирать свою юрту!';

  @override
  String get yurtNoteEach => 'Каждая игра — новая часть';

  @override
  String get yurtNoteFinal => 'Түндүк — награда за финал';

  @override
  String get yurtNoteComplete => 'Твоя юрта собрана!';

  @override
  String get tabProgress => 'Прогресс';

  @override
  String get tabSettings => 'Настройки';

  @override
  String seriesCount(int n) {
    return '$n подряд';
  }

  @override
  String hintReasonLow(int price) {
    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: '$price очка',
      many: '$price очков',
      few: '$price очка',
      one: '$price очко',
    );
    return 'Нужно $_temp0';
  }

  @override
  String hintReasonLimit(int limit) {
    return '$limit/$limit · Лимит исчерпан';
  }

  @override
  String get hintReasonOption => 'Один неверный вариант убран';

  @override
  String get hintSelectFirst => 'Сначала выбери';

  @override
  String get hintsForbidden => 'Без подсказок';

  @override
  String get chooseAnswer => 'Выбери ответ';

  @override
  String repeatProgress(int done, int total) {
    return 'Повтор · $done/$total без подсказки';
  }

  @override
  String progressRepeat(int i, int n) {
    return '$i/$n · Повтор';
  }

  @override
  String progressCount(int i, int n) {
    return '$i/$n';
  }

  @override
  String timerSemantics(int n) {
    return 'Осталось $n с';
  }

  @override
  String secondsShort(int n) {
    return '$n с';
  }

  @override
  String speedBonusOpen(int n) {
    return 'Быстро +$n';
  }

  @override
  String speedBonusClosed(int n) {
    return '+$n закрыт';
  }

  @override
  String get correctShort => 'Верно';

  @override
  String get wrongShort => 'Неверно';

  @override
  String get answerRemoved => 'Убран';

  @override
  String get expertNote => 'Пример · проверит эксперт';

  @override
  String get expertNoteSentence => 'Пример — проверит эксперт.';

  @override
  String gainAnswer(int n) {
    return 'За ответ +$n';
  }

  @override
  String gainSpeed(int n) {
    return 'скорость +$n';
  }

  @override
  String get streakReset => 'Серия сброшена';

  @override
  String get nextButton => 'Дальше';

  @override
  String get roleTitle => 'Твоя роль в раунде';

  @override
  String get roleGirl => 'Девушка';

  @override
  String get roleBoy => 'Парень';

  @override
  String get roleSelected => 'Выбрано';

  @override
  String get roleChoose => 'Выбери';

  @override
  String firstPassBonus(int a, int b, int c) {
    return 'Первое прохождение: +$a / +$b / +$c';
  }

  @override
  String get passPreviousLevel => 'Пройди предыдущий уровень';

  @override
  String modeRoundInfo(int n, int need) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n задания',
      many: '$n заданий',
      few: '$n задания',
      one: '$n задание',
    );
    return '$_temp0 · проход $need/$n';
  }

  @override
  String levelButtonSemantics(int n, String state) {
    return 'Уровень $n, $state';
  }

  @override
  String get levelStatePassed => 'пройден';

  @override
  String get levelStateOpen => 'открыт';

  @override
  String get levelStateLocked => 'закрыт';

  @override
  String get profileTitle => 'Профиль';

  @override
  String get profileMotto => 'Ещё один шаг к знаниям';

  @override
  String get editProfile => 'Редактировать профиль';

  @override
  String get profileLocal => 'Профиль хранится на этом устройстве. Регистрация не нужна.';

  @override
  String get progressTitle => 'Прогресс';

  @override
  String get partStatusEarned => 'Собрано';

  @override
  String get partStatusWaiting => 'Впереди';

  @override
  String get partStatusFinal => 'Финал';

  @override
  String get gamesResultsTitle => 'Игры и лучшие результаты';

  @override
  String get reviewMistakes => 'Повторить ошибки';

  @override
  String get mistakesScreenTitle => 'Повторение';

  @override
  String get mistakesIntro => 'Вопрос уйдёт из списка после двух верных ответов подряд без подсказки.';

  @override
  String get repeatChip => 'Повтор';

  @override
  String mistakesFooter(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n вопросов',
      many: '$n вопросов',
      few: '$n вопросов',
      one: '$n вопроса',
    );
    return 'До $_temp0 вернутся в следующем раунде.';
  }

  @override
  String get startReview => 'Начать повторение';

  @override
  String mistakeRemoved(String term) {
    return '$term убран из списка';
  }

  @override
  String mistakeRemovedNote(int n) {
    return '$n/$n · Два верных ответа без подсказки';
  }

  @override
  String get mistakesEmptyTitle => 'Ошибок пока нет!';

  @override
  String get mistakesEmptyBody => 'Продолжай учиться. Ошибки появятся здесь.';

  @override
  String get toGames => 'К играм';

  @override
  String get rewardTitle => 'Награда';

  @override
  String get newPartTitle => 'Новая часть юрты!';

  @override
  String get rewardAllLevels => 'Все три уровня пройдены';

  @override
  String get graphicsTitle => 'Графика';

  @override
  String get graphicsOfferTitle => 'Сделаем игру плавнее';

  @override
  String get graphicsOfferBody => 'Отключим необязательные анимации. Задания, цвета и подсказки останутся.';

  @override
  String get graphicsOfferNote => 'Выбор можно изменить в настройках.';

  @override
  String get graphicsEnable => 'Включить';

  @override
  String get graphicsNotNow => 'Не сейчас';

  @override
  String get graphicsEnabled => 'Включено';

  @override
  String get backToGames => 'Вернуться к играм';

  @override
  String get contentErrorTitle => 'Игра временно недоступна';

  @override
  String get contentErrorBody => 'Остальные игры работают. Выбери другую.';

  @override
  String get otherGames => 'Другие игры';

  @override
  String get resultsTitle => 'Результаты';

  @override
  String get levelPassedTitle => 'Уровень пройден!';

  @override
  String get levelFailedTitle => 'Попробуй ещё раз!';

  @override
  String correctOfThreshold(int c, int n, int need) {
    return 'Верно $c/$n · Порог: $need/$n';
  }

  @override
  String get rowAnswers => 'За ответы';

  @override
  String get rowLevelBonus => 'Бонус за уровень';

  @override
  String get rowBalance => 'Баланс';

  @override
  String get rowHints => 'Подсказки';

  @override
  String get nextLevelOpened => 'Следующий уровень открыт.';

  @override
  String needCorrect(int need) {
    String _temp0 = intl.Intl.pluralLogic(
      need,
      locale: localeName,
      other: '$need верного ответа',
      many: '$need верных ответов',
      few: '$need верных ответа',
      one: '$need верный ответ',
    );
    return 'Для прохождения нужно $_temp0.';
  }

  @override
  String get mistakesCard => 'Ошибки';

  @override
  String get mistakesReturn => 'Вернутся в следующих раундах.';

  @override
  String get noMistakesShort => 'Ошибок нет';

  @override
  String get bonusAlreadyTaken => 'Бонус уже получен. Повторно не начисляется.';

  @override
  String get modeFamilyTree => 'Семейное дерево';

  @override
  String get modeFamilyReverse => 'Обратный режим';

  @override
  String get modeFamilyBuild => 'Собери дерево';

  @override
  String get modeHerdQuiz => 'Возраст и название';

  @override
  String get modeHerdGrow => 'Вырасти животное';

  @override
  String get modeHerdScale => 'Возрастная шкала';

  @override
  String get modeSpeechMakal => 'Дополнить пословицу';

  @override
  String get modeSpeechRiddle => 'Загадка';

  @override
  String get modeSpeechAssemble => 'Сборка пословицы';

  @override
  String get modeSpeechLines => 'Загадка по строчкам';

  @override
  String get modeHorseSingle => 'По одной лошади';

  @override
  String get modeHorseHerd => 'Табун';

  @override
  String get modeHorseCatch => 'Поймай лошадь';

  @override
  String get modeTableSingle => 'По одному устукану';

  @override
  String get modeTableDish => 'Всё блюдо';

  @override
  String get modeTableGuest => 'Неожиданный гость';

  @override
  String dailyHomeSubtitle(int n, int reward) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n вопроса',
      many: '$n вопросов',
      few: '$n вопроса',
      one: '$n вопрос',
    );
    return '$_temp0 · за $n/$n +$reward';
  }

  @override
  String get dailyDoneToday => 'На сегодня выполнено';

  @override
  String finalOpenSubtitle(int n, int pass) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n вопроса',
      many: '$n вопросов',
      few: '$n вопроса',
      one: '$n вопрос',
    );
    return '$_temp0 · L3 · порог $pass/$n';
  }

  @override
  String finalLockedSubtitle(int total, int n) {
    return 'Собери $total частей · $n/$total';
  }

  @override
  String rewardFinalNote(int pass, int n) {
    return 'Финал: не меньше $pass из $n';
  }

  @override
  String get rowPieces => 'За куски';

  @override
  String get rowPerfectDishes => 'За идеальные блюда';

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
    return '$n-я строка';
  }

  @override
  String riddleLineLater(int n) {
    return '$n-я строка · позже';
  }

  @override
  String riddleLinesNote(int n) {
    return 'Новая строка каждые $n с';
  }

  @override
  String pointsShort(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n очка',
      many: '$n очков',
      few: '$n очка',
      one: '$n очко',
    );
    return '$_temp0';
  }

  @override
  String get malchyQuestion => 'Как называют животное этого возраста?';

  @override
  String get horseReturned => 'Вернулась · без штрафа';

  @override
  String get penRemoved => 'Один загон убран';

  @override
  String get dragHintHorseShort => 'Лошадь, затем загон';

  @override
  String get catchTitle => 'Поймай и отведи в загон';

  @override
  String get horseTitle => 'Отведи лошадь в загон';

  @override
  String penSemantics(String term, String ru) {
    return 'Загон $term · $ru';
  }

  @override
  String horseSemantics(int n) {
    return 'Лошадь $n. Выбери, затем загон.';
  }

  @override
  String herdCounts(int h, int hn, int i, int n) {
    return 'Табун $h/$hn · Лошадь $i/$n';
  }

  @override
  String get penStatusHere => 'Сюда';

  @override
  String get penStatusRemoved => 'Убран';

  @override
  String get penStatusAccepted => 'Принял';

  @override
  String get penStatusRejected => 'Отказ';

  @override
  String get penStatusCorrect => 'Верный';

  @override
  String correctPen(String name) {
    return 'Верный загон: $name';
  }

  @override
  String gainPoints(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n очка',
      many: '$n очков',
      few: '$n очка',
      one: '$n очко',
    );
    return '+$_temp0';
  }

  @override
  String herdSummary(int i, int n) {
    return 'Табун $i/$n';
  }

  @override
  String get pieceReturned => 'Вернулся · без штрафа';

  @override
  String get recipientRemoved => 'Один получатель убран';

  @override
  String get dragHintTableShort => 'Кусок, затем родственник';

  @override
  String guestNew(String name) {
    return 'Новый: $name';
  }

  @override
  String get guestComing => 'Гость придёт';

  @override
  String dishCount(int i, int n) {
    return 'Блюдо $i/$n';
  }

  @override
  String get confirmShort => 'Подтвердить';

  @override
  String pieceSemantics(int n, String name) {
    return 'Кусок $n · $name';
  }

  @override
  String tableAnswer(String piece, String who) {
    return 'Верный ответ: $piece · $who';
  }

  @override
  String get dishFailedStatus => 'Блюдо провалено · Уважение 0';

  @override
  String dishPerfectStatus(int bonus, int respect) {
    return 'Идеально · +$bonus · Уважение $respect';
  }

  @override
  String dishPlainStatus(int respect) {
    return 'За блюдо +0 · Уважение $respect';
  }

  @override
  String dishSummaryTitleN(int i, int n, int ok, int total) {
    return 'Блюдо $i/$n · $ok/$total';
  }

  @override
  String get pieceNotGiven => 'Не роздан: блюдо провалено.';

  @override
  String get nextDish => 'Следующее блюдо';

  @override
  String respectN(int n) {
    return 'Уважение $n';
  }

  @override
  String get waitingGuest => 'Ждём';

  @override
  String get guestNewShort => 'Новый гость';

  @override
  String get guestWaitShort => 'Ждём гостя';

  @override
  String get tableCentre => 'Раздай';

  @override
  String get reassign => 'Перераздай';

  @override
  String get exampleMark => 'Пример *';

  @override
  String get assembleScalePrompt => 'Расставь названия по возрасту';

  @override
  String get assembleScaleNote => 'От младшего к старшему';

  @override
  String get assembleProverbPrompt => 'Собери пословицу';

  @override
  String get assembleInstruction => 'Плашка  /  место, или перетащи';

  @override
  String get assembleInstructionCompact => 'Плашка, затем место · пример *';

  @override
  String assembleSlot(int n, String label) {
    return 'Место $n · $label';
  }

  @override
  String proverbSpeedNote(int points, int seconds) {
    return '+$points быстрее $seconds с';
  }

  @override
  String gainPointsSpeed(int n, int speed) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n очка',
      many: '$n очков',
      few: '$n очка',
      one: '$n очко',
    );
    return '+$_temp0 · +$speed за скорость';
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
  String get practicePrefix => 'Тренировка';

  @override
  String dailyGamesOne(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n игры',
      many: '$n игр',
      few: '$n игры',
      one: '$n игра',
    );
    return '$_temp0 · по одному вопросу';
  }

  @override
  String dailyStreakDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n дня',
      many: '$n дней',
      few: '$n дня',
      one: '$n день',
    );
    return '$_temp0 подряд';
  }

  @override
  String dailyRewardRule(int n, int reward) {
    return 'За $n/$n +$reward · один раз в день';
  }

  @override
  String dailyLocalDate(String date) {
    return 'Местная дата: $date';
  }

  @override
  String get dailyFirstRound => 'Первый раунд: очки за ответы';

  @override
  String get dailyPracticeRule => 'Повтор: тренировка без очков';

  @override
  String dailyRewardHint(int n) {
    return 'Дойди до $n/$n, чтобы получить награду';
  }

  @override
  String get dailyRewardTaken => 'Награда получена';

  @override
  String dailyStreakSaved(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n дня',
      many: '$n дней',
      few: '$n дня',
      one: '$n день',
    );
    return '$_temp0 подряд · очки сохранены';
  }

  @override
  String dailyStreakPractice(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n дня',
      many: '$n дней',
      few: '$n дня',
      one: '$n день',
    );
    return '$_temp0 подряд · тренировка';
  }

  @override
  String get repeatButton => 'Повторить';

  @override
  String scoreThreshold(int c, int n, int need) {
    return '$c/$n · Порог $need/$n';
  }

  @override
  String get rowBonus => 'Бонус';

  @override
  String get noMistakesPraise => 'Отличная работа!';

  @override
  String examLanding(int n, int level) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n вопроса',
      many: '$n вопросов',
      few: '$n вопроса',
      one: '$n вопрос',
    );
    return '$_temp0 · уровень $level · без подсказок';
  }

  @override
  String examLockedTitle(int n) {
    return 'Собери $n частей';
  }

  @override
  String examLockedBody(int games, int levels) {
    return 'Пройди все $levels уровня каждой из $games игр.';
  }

  @override
  String get examOpenTitle => 'Путь к түндүк открыт';

  @override
  String examOpenThreshold(int pass, int n) {
    return 'Порог: $pass из $n верных';
  }

  @override
  String get examStart => 'Начать финал';

  @override
  String get examPassedTitle => 'Испытание пройдено!';

  @override
  String get examFailedTitle => 'Попробуй ещё раз!';

  @override
  String newPartLine(String part) {
    return 'Новая часть: $part';
  }

  @override
  String get seeReward => 'Посмотреть награду';
}
