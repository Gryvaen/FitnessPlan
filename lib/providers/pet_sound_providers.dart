import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core_providers.dart';

/// 动画音效开关（卡卡主页、画轴页右上角的喇叭）。默认关。
final petSoundEnabledProvider = NotifierProvider<PetSoundEnabled, bool>(
  PetSoundEnabled.new,
);

class PetSoundEnabled extends Notifier<bool> {
  static const key = 'pet_sound_enabled';

  @override
  bool build() {
    try {
      return ref.read(sharedPreferencesProvider).getBool(key) ?? false;
    } catch (_) {
      // 测试和预览里没有 SharedPreferences：静音。
      return false;
    }
  }

  Future<void> set(bool on) async {
    if (state == on) return;
    state = on;
    try {
      await ref.read(sharedPreferencesProvider).setBool(key, on);
    } catch (e) {
      // 没存下来也照样生效，只是下次打开回到默认。
      debugPrint('pet sound pref not saved: $e');
    }
  }

  Future<void> toggle() => set(!state);

  /// 清空数据 / 导入备份后重新读取。
  void reload() => state = build();
}

/// 真正出声的那一层（测试里换成假的）。
abstract class PetSoundBackend {
  Future<void> playEffect(Source source, double volume);
  Future<void> setClip(Source? source);
  Future<void> startLoop(Source source, double volume);
  Future<void> stopLoop();
  Future<void> stopAll();
}

final petSoundBackendProvider = Provider<PetSoundBackend>((ref) {
  final backend = AudioplayersSoundBackend();
  ref.onDispose(backend.dispose);
  return backend;
});

/// 播动画音效：开关关着时什么都不做，关掉的那一刻所有声音立即停。
final petSoundProvider = Provider<PetSound>((ref) {
  final sound = PetSound(ref.watch(petSoundBackendProvider), ref);
  ref.listen(petSoundEnabledProvider, (_, on) {
    if (!on) sound.stopAll();
  });
  return sound;
});

class PetSound {
  PetSound(this._backend, this._ref);

  final PetSoundBackend _backend;
  final Ref _ref;

  bool get enabled => _ref.read(petSoundEnabledProvider);

  /// 一次性音效：安装包里的素材（`assets/` 开头的完整路径）。
  void asset(String asset, {double volume = 1}) {
    if (!enabled) return;
    _run(_backend.playEffect(AssetSource(_bundlePath(asset)), volume));
  }

  /// 一次性音效：下载到本地的文件。
  void file(String path, {double volume = 1}) {
    if (!enabled) return;
    _run(_backend.playEffect(DeviceFileSource(path), volume));
  }

  /// The active animation has one channel so interrupted idle clips stop.
  void clip(String? path) {
    if (!enabled) return;
    final source = path == null
        ? null
        : path.startsWith('assets/')
        ? AssetSource(_bundlePath(path))
        : DeviceFileSource(path);
    _run(_backend.setClip(source));
  }

  /// 循环的环境声（同时只有一路）。
  void loop(String asset, {double volume = 0.35}) {
    if (!enabled) return;
    _run(_backend.startLoop(AssetSource(_bundlePath(asset)), volume));
  }

  void stopLoop() => _run(_backend.stopLoop());

  void stopAll() => _run(_backend.stopAll());

  // AssetSource 自己会加 `assets/` 前缀。
  static String _bundlePath(String asset) =>
      asset.startsWith('assets/') ? asset.substring('assets/'.length) : asset;

  // 音效只是点缀：播不出来（没有声卡、文件坏了）不能影响页面。
  static void _run(Future<void> f) {
    unawaited(
      f.catchError((Object e) {
        debugPrint('pet sound failed: $e');
      }),
    );
  }
}

/// audioplayers 实现：三个一次性播放器轮流用（可以叠着响），一个循环
/// 播放器放环境声。不抢音频焦点、iOS 上跟随静音键。播放器第一次出声时才
/// 创建，没开声音时不碰插件。
class AudioplayersSoundBackend implements PetSoundBackend {
  static const _poolSize = 3;

  final _pool = <AudioPlayer>[];
  var _next = 0;
  AudioPlayer? _loop;
  AudioPlayer? _clip;
  Future<void> _clipQueue = Future.value();
  Future<void>? _configured;

  static final _context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  Future<void> _configure() =>
      _configured ??= AudioPlayer.global.setAudioContext(_context);

  Future<AudioPlayer> _effectPlayer() async {
    await _configure();
    if (_pool.length < _poolSize) {
      final p = AudioPlayer();
      await p.setReleaseMode(ReleaseMode.stop);
      _pool.add(p);
      return p;
    }
    final p = _pool[_next];
    _next = (_next + 1) % _poolSize;
    return p;
  }

  @override
  Future<void> playEffect(Source source, double volume) async {
    final p = await _effectPlayer();
    await p.stop();
    await p.play(source, volume: volume);
  }

  @override
  Future<void> setClip(Source? source) {
    final action = _clipQueue.then((_) async {
      await _clip?.stop();
      if (source == null) return;
      await _configure();
      final player = _clip ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.play(source);
    });
    _clipQueue = action.catchError((Object _) {});
    return action;
  }

  @override
  Future<void> startLoop(Source source, double volume) async {
    await _configure();
    final p = _loop ??= AudioPlayer();
    await p.setReleaseMode(ReleaseMode.loop);
    await p.play(source, volume: volume);
  }

  @override
  Future<void> stopLoop() async => _loop?.stop();

  @override
  Future<void> stopAll() async {
    await Future.wait([
      for (final p in _pool) p.stop(),
      stopLoop(),
      setClip(null),
    ]);
  }

  void dispose() {
    for (final p in _pool) {
      unawaited(p.dispose());
    }
    unawaited(_loop?.dispose());
    unawaited(_clipQueue.then((_) => _clip?.dispose()));
  }
}
