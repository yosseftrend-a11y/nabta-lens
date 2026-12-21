import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:web/web.dart' as web;

/// مشغل واحد للتطبيق كله. Safari على الآيفون بيسمح للمشغل يشتغل بعد كده من غير لمسة،
/// بشرط إنه اشتغل مرة وهو جوه لمسة من الزائر. فأول لمسة في أي حتة بتفتحه بصوت ساكت.
class Voice {
  static web.HTMLAudioElement? _el;
  static bool _unlocked = false;

  /// في تسجيل اتطلب ولسه مبدأش (المتصفح منعه). أي لمسة جاية بتشغّله.
  static bool _pending = false;
  static final _ended = StreamController<void>.broadcast();
  static final _failed = StreamController<void>.broadcast();

  static const _silent = 'data:audio/wav;base64,UklGRuwAAABXQVZFZm10IBAAAAABAAEAQB8AAEAfAAABAAgAZGF0YcgAAACAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgA==';

  static void init() {
    if (_el != null) return;
    final el = _el = web.HTMLAudioElement()
      ..preload = 'auto'
      ..setAttribute('playsinline', '');
    el.addEventListener('playing', ((web.Event _) {
      _unlocked = true;
      if (!el.src.startsWith('data:')) _pending = false;
    }).toJS);
    el.addEventListener('ended', ((web.Event _) {
      if (!el.src.startsWith('data:')) _ended.add(null);
    }).toJS);
    el.addEventListener('error', ((web.Event _) {
      if (_pending && !el.src.startsWith('data:')) {
        _pending = false;
        _failed.add(null);
      }
    }).toJS);

    void onGesture(web.Event _) {
      if (_pending && el.paused) {
        el.play().toDart.ignore();
      } else if (!_unlocked && el.paused && (el.src.isEmpty || el.src.startsWith('data:'))) {
        el.src = _silent;
        el.play().toDart.ignore();
      }
    }

    for (final type in ['touchend', 'click', 'keydown']) {
      web.document.addEventListener(type, onGesture.toJS, true.toJS);
    }
  }

  Stream<void> get onComplete => _ended.stream;
  Stream<void> get onFailed => _failed.stream;

  /// لازم تتنادى من جوه لمسة الزائر ومن غير أي انتظار قبلها.
  Future<bool> play(String plantId) {
    init();
    final el = _el!;
    _pending = true;
    el
      ..src = ui_web.assetManager.getAssetUrl('assets/audio/$plantId.mp3')
      ..currentTime = 0;
    el.play().toDart.ignore();
    return Future.value(true);
  }

  void stop() {
    _pending = false;
    _el?.pause();
  }

  void dispose() => stop();
}
