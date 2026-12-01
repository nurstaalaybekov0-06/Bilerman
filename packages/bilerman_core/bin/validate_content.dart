import 'dart:io';

import 'package:bilerman_core/bilerman_core.dart';

/// Валидатор контента для scripts/verify.sh.
/// Использование: dart run bilerman_core:validate_content [--root <repo>] [--allow-unavailable g1,g2]
/// --allow-unavailable — игры, контент которых ещё в работе: их ошибки не валят проверку,
/// но в приложении они честно показываются недоступными.
void main(List<String> args) {
  var root = '.';
  var allowed = <String>{};
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--root') root = args[++i];
    if (args[i] == '--allow-unavailable') allowed = args[++i].split(',').where((s) => s.isNotEmpty).toSet();
  }

  final config = GameConfig.fromJsonString(File('$root/assets/config/game_config.json').readAsStringSync());
  final files = <String, String?>{};
  for (final name in ContentFiles.all) {
    final f = File('$root/assets/content/$name');
    files[name] = f.existsSync() ? f.readAsStringSync() : null;
  }

  AssetInfo? probe(String path) {
    final f = File('$root/$path');
    if (!f.existsSync()) return null;
    final head = f.openSync()..setPositionSync(0);
    final bytes = head.readSync(12);
    head.closeSync();
    final isWebp =
        bytes.length == 12 &&
        String.fromCharCodes(bytes, 0, 4) == 'RIFF' &&
        String.fromCharCodes(bytes, 8, 12) == 'WEBP';
    return AssetInfo(bytes: f.lengthSync(), isWebp: isWebp);
  }

  final bundle = parseContent(files, config: config, assets: probe);
  var failed = false;
  for (final g in GameId.values) {
    final errors = bundle.errorsFor(g);
    if (errors.isEmpty) continue;
    final tolerated = allowed.contains(g.id);
    stdout.writeln(
      '${tolerated ? '…' : '✗'} ${g.id}: недоступна (${errors.length} ошиб.)${tolerated ? ' — в работе' : ''}',
    );
    for (final e in errors.take(20)) {
      stdout.writeln('    $e');
    }
    if (!tolerated) failed = true;
  }
  final warnings = bundle.issues.where((i) => !i.isError).toList();
  if (warnings.isNotEmpty) stdout.writeln('Предупреждений: ${warnings.length}');
  for (final w in warnings.take(30)) {
    stdout.writeln('    $w');
  }

  stdout.writeln('\nОбъём контента (есть / нужно):');
  for (final l in volumeReport(bundle, config)) {
    stdout.writeln('  ${l.ok ? '✓' : '·'} ${l.game?.id ?? '—'}: ${l.what}: ${l.have} / ${l.need} (${l.source})');
  }
  stdout.writeln('Записей ждут эксперта: ${needsExpertCount(bundle)}');
  stdout.writeln(failed ? '\nВАЛИДАТОР: ОШИБКИ' : '\nВАЛИДАТОР: ОК (структура), нехватка объёма — см. выше');
  exit(failed ? 1 : 0);
}
