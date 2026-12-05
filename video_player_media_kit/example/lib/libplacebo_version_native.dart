import 'package:media_kit/media_kit.dart';

Future<String> readLibplaceboVersion(Player player) async {
  final platform = player.platform;
  return platform is NativePlayer
      ? await platform.getProperty('libplacebo-version')
      : '';
}
