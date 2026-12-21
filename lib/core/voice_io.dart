import 'package:audioplayers/audioplayers.dart';

class Voice {
  /// مش محتاجين تجهيز على الموبايل.
  static void init() {}

  final _player = AudioPlayer();

  /// التسجيل خلص.
  Stream<void> get onComplete => _player.onPlayerComplete;

  /// التسجيل مش موجود أو مقدرش يشتغل بعد ما بدأ.
  Stream<void> get onFailed => const Stream.empty();

  /// بيرجع false لو التسجيل مقدرش يبدأ.
  Future<bool> play(String plantId) async {
    try {
      await _player.play(AssetSource('audio/$plantId.mp3'));
      return true;
    } catch (_) {
      return false;
    }
  }

  void stop() => _player.stop();

  void dispose() => _player.dispose();
}
