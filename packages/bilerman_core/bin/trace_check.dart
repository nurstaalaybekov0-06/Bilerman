import 'dart:io';

/// Трассировка требований → тесты (docs/TRACEABILITY.md).
/// Использование: dart run bilerman_core:trace_check [--root <repo>] [--write]
///
/// Падает (код 1), если:
///  - в тестах встречается ID, которого нет в REQUIREMENTS.md (опечатка);
///  - в TRACEABILITY.md стоит ✅, а доказательства нет.
/// Остальное — отчёт: какие требования пока без автотестов.
void main(List<String> args) {
  var root = '.';
  var write = false;
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--root') root = args[++i];
    if (args[i] == '--write') write = true;
  }

  final reqLine = RegExp(r'^\| (REQ-[0-9.]+-\d+) \| (ОСН\*?|ДОП|ЗАДЕЛ) \|.*\| ([^|]*) \|\s*$');
  final reqs = <String, ({String priority, String check})>{};
  for (final line in File('$root/docs/REQUIREMENTS.md').readAsLinesSync()) {
    final m = reqLine.firstMatch(line);
    if (m != null) reqs[m.group(1)!] = (priority: m.group(2)!, check: m.group(3)!.trim());
  }

  final idPattern = RegExp(r'REQ-\d+(?:\.\d+)?-\d+');
  final testsByReq = <String, Set<String>>{};
  final unknown = <String>{};
  for (final dir in ['test', 'packages/bilerman_core/test', 'integration_test']) {
    final d = Directory('$root/$dir');
    if (!d.existsSync()) continue;
    for (final f in d.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('_test.dart'))) {
      final name = f.path.substring(root.length + 1);
      for (final m in idPattern.allMatches(f.readAsStringSync())) {
        final id = m.group(0)!;
        if (id.startsWith('REQ-8-')) continue;
        if (!reqs.containsKey(id)) {
          unknown.add('$id ($name)');
          continue;
        }
        testsByReq.putIfAbsent(id, () => {}).add(name);
      }
    }
  }

  // Скрипты verify.sh тоже доказательство (платформа, шрифты, ассеты): ID в комментарии-шапке.
  final scriptsByReq = <String, Set<String>>{};
  final scriptsDir = Directory('$root/scripts');
  if (scriptsDir.existsSync()) {
    for (final f in scriptsDir.listSync().whereType<File>()) {
      final name = f.path.split('/').last;
      for (final m in idPattern.allMatches(f.readAsStringSync())) {
        final id = m.group(0)!;
        if (reqs.containsKey(id)) scriptsByReq.putIfAbsent(id, () => {}).add(name);
      }
    }
  }

  final traceFile = File('$root/docs/TRACEABILITY.md');
  final traceLines = traceFile.readAsLinesSync();
  final rowPattern = RegExp(r'^\| (REQ-[0-9.]+-\d+) \| ([^|]*) \| ([^|]*) \| ([^|]*) \| ([^|]*) \|\s*$');
  final problems = <String>[];
  final out = <String>[];
  for (final line in traceLines) {
    final m = rowPattern.firstMatch(line);
    if (m == null) {
      out.add(line);
      continue;
    }
    final id = m.group(1)!;
    var evidence = m.group(4)!.trim();
    final status = m.group(5)!.trim();
    final tests = testsByReq[id];
    final scripts = scriptsByReq[id];
    if (tests != null || scripts != null) {
      // Автоматическая часть доказательства — тесты и скрипты; ручные пометки после « ; » сохраняются.
      // Строка, где была только пометка, после trim начинается с «; » — её тоже сохраняем.
      final manual = evidence.startsWith('; ')
          ? ' $evidence'
          : evidence.contains(' ; ')
          ? evidence.substring(evidence.indexOf(' ; '))
          : '';
      final parts = [
        if (tests != null) 'тесты: ${(tests.toList()..sort()).map((t) => t.split('/').last).join(', ')}',
        if (scripts != null) 'скрипт: ${(scripts.toList()..sort()).join(', ')}',
      ];
      evidence = '${parts.join('; ')}$manual';
    }
    if (status == '✅' && evidence.isEmpty) problems.add('$id: ✅ без доказательства');
    out.add('| $id | ${m.group(2)!.trim()} | ${m.group(3)!.trim()} | $evidence | $status |');
  }
  if (write) traceFile.writeAsStringSync('${out.join('\n')}\n');

  // Отчёт.
  final byPriority = <String, (int, int)>{};
  final missingCore = <String>[];
  for (final e in reqs.entries) {
    final p = e.value.priority.replaceAll('*', '');
    final has = testsByReq.containsKey(e.key) || scriptsByReq.containsKey(e.key);
    final (n, t) = byPriority[p] ?? (0, 0);
    byPriority[p] = (n + (has ? 1 : 0), t + 1);
    final manualOnly = RegExp(r'^\s*(manual|review)').hasMatch(e.value.check);
    if (p == 'ОСН' && !has && !manualOnly) missingCore.add(e.key);
  }
  stdout.writeln('Требования с автопроверкой (тест или скрипт):');
  for (final p in ['ОСН', 'ДОП', 'ЗАДЕЛ']) {
    final (n, t) = byPriority[p] ?? (0, 0);
    stdout.writeln('  $p: $n / $t');
  }
  stdout.writeln('ОСН без автопроверки (${missingCore.length}): ${missingCore.join(', ')}');
  for (final u in unknown) {
    problems.add('неизвестный ID в тесте: $u');
  }
  for (final p in problems) {
    stdout.writeln('✗ $p');
  }
  stdout.writeln(problems.isEmpty ? 'trace_check: ОК' : 'trace_check: ОШИБКИ');
  exit(problems.isEmpty ? 0 : 1);
}
