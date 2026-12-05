import 'dart:async';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';

import 'libplacebo_version_stub.dart'
    if (dart.library.io) 'libplacebo_version_native.dart';

final _reports = _PlayerReports();

Player createExamplePlayer() {
  final player = Player(
    configuration: const PlayerConfiguration(logLevel: MPVLogLevel.v),
  );
  _reports.observe(player);
  return player;
}

class _PlayerReports extends ChangeNotifier {
  String? version;
  final renderers = <int, String>{};
  int _nextId = 0;

  void observe(Player player) {
    final id = ++_nextId;
    renderers[id] = 'Not reported';
    player.stream.log.listen(
      (event) {
        recordPlaybackDiagnostic(id, event);
        if (event.prefix != 'libmpv_render') return;
        final renderer = switch (event.text.trim()) {
          'Using the gpu-next renderer.' => 'gpu-next (libplacebo)',
          'Using the gpu renderer.' => 'gpu (legacy renderer)',
          _ => null,
        };
        if (renderer != null && renderers[id] != renderer) {
          renderers[id] = renderer;
          notifyListeners();
        }
      },
      onDone: () {
        renderers.remove(id);
        notifyListeners();
      },
    );
    notifyListeners();
    unawaited(_readVersion(player));
  }

  Future<void> _readVersion(Player player) async {
    try {
      final result = await readLibplaceboVersion(player);
      if (result.isNotEmpty && result != version) {
        version = result;
        notifyListeners();
      }
    } on AssertionError {
      // The player was disposed before the property query completed.
    } on Exception {
      // Older or unavailable backends may not expose the version.
    }
  }
}

class LibplaceboInfoButton extends StatelessWidget {
  const LibplaceboInfoButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'libplacebo info',
      icon: const Icon(Icons.info_outline),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('libplacebo'),
          content: ListenableBuilder(
            listenable: _reports,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Version reported by mpv: ${_reports.version ?? "Not reported"}',
                ),
                const SizedBox(height: 12),
                if (_reports.renderers.isEmpty)
                  const Text('No active media_kit player.'),
                for (final entry in _reports.renderers.entries)
                  Text('Player ${entry.key} renderer: ${entry.value}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
}
