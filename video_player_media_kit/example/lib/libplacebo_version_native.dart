import 'dart:io';

import 'package:media_kit/media_kit.dart';

// Keep the first errors available over SSH even when later frames repeat them.
final _diagnostics = <String>{};
final _logFile = File('${Directory.systemTemp.path}/media-kit-render.log');

void recordPlaybackDiagnostic(int playerId, PlayerLog event) {
  if (!Platform.isIOS || _diagnostics.length >= 128) return;
  if (!const {'warn', 'error', 'fatal'}.contains(event.level) &&
      !event.text.startsWith('Using the gpu') &&
      !event.text.startsWith('Using hardware decoding')) {
    return;
  }
  final line =
      'player=$playerId [${event.level}] [${event.prefix}] ${event.text}';
  final first = _diagnostics.isEmpty;
  if (!_diagnostics.add(line)) return;
  try {
    _logFile.writeAsStringSync(
      '${DateTime.now().toIso8601String()} $line\n',
      mode: first ? FileMode.write : FileMode.append,
    );
  } on FileSystemException {
    // Playback can continue if the diagnostic file is unavailable.
  }
}

Future<String> readLibplaceboVersion(Player player) async {
  final platform = player.platform;
  return platform is NativePlayer
      ? await platform.getProperty('libplacebo-version')
      : '';
}
