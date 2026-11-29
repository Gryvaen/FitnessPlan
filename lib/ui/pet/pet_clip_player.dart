import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../data/repositories/pet_pack_repository.dart';
import '../../domain/pet.dart';

/// 播放卡卡某一级的逐帧动画片段（透明动画 WebP）。
///
/// 自己用一个 [Ticker] 按每帧时长调 `getNextFrame`（Flutter 自带的动图播放
/// 不理会 [TickerMode]，也没法知道一段什么时候播完）。待机时按
/// [petNextIdle] 在 P0 循环、去 P1、插播专属动作之间随机串接；外部用
/// [PetClipPlayerState.play] 插入一段（停在 P1 时先回到 P0）。
///
/// 第一帧解出来之前、以及系统关闭动画时，显示 [still]（就是 P0 姿势）。
class PetClipPlayer extends StatefulWidget {
  const PetClipPlayer({
    super.key,
    required this.source,
    required this.still,
    this.entry,
    this.onClipStart,
    this.onClipStop,
    this.random,
  });

  final PetClipSource source;

  /// 标准姿势的静态图（已经解码好的 widget，例如 Image.asset）。
  final Widget still;

  /// 进来先播的一段（可为 null：直接待机）。
  final PetClip? entry;

  /// 每段开始播放时回调（记忆「上一次的动作」等）。
  final ValueChanged<PetClip>? onClipStart;
  final VoidCallback? onClipStop;

  final math.Random? random;

  @override
  State<PetClipPlayer> createState() => PetClipPlayerState();
}

class _Loaded {
  _Loaded(this.clip, this.codec);

  final PetClip clip;
  final ui.Codec codec;
}

class PetClipPlayerState extends State<PetClipPlayer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  late final math.Random _random = widget.random ?? math.Random();

  /// 当前帧（显示用）。
  ui.Image? _image;
  _Loaded? _current;
  int _frameIndex = 0;

  /// 当前帧什么时候换下一帧（ticker 时间）。
  Duration _nextAt = Duration.zero;
  Duration _now = Duration.zero;
  bool _busy = false;

  /// 外部插入、等当前段播完再播的片段。
  PetClip? _queued;

  /// 预先解码好的下一段。
  Future<_Loaded?>? _next;
  PetClip? _nextClip;

  PetClip? _lastAct;
  Duration _lastActAt = Duration.zero;
  Duration _actGap = const Duration(seconds: 10);

  bool _disposed = false;

  Set<PetClip> get _available => widget.source.clips.keys.toSet();

  /// 正在播的片段（测试 / 调试用）。
  PetClip? get clip => _current?.clip;

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _pickActGap();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final run = !_reduceMotion && TickerMode.valuesOf(context).enabled;
    if (run && !_ticker.isActive) {
      _ticker.start();
      if (_current == null && !_busy) _startClip(_firstClip());
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
      widget.onClipStop?.call();
      // Ticker 重新开始时从 0 计时。
      _now = Duration.zero;
      _nextAt = Duration.zero;
      _lastActAt = Duration.zero;
    }
  }

  @override
  void didUpdateWidget(PetClipPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.source, widget.source)) {
      _next = null;
      _nextClip = null;
      _current?.codec.dispose();
      _current = null;
      if (_ticker.isActive) _startClip(_firstClip());
    }
  }

  PetClip? _firstClip() {
    final e = widget.entry;
    if (e != null && _available.contains(e)) return e;
    return petNextIdle(
      random: _random,
      available: _available,
      current: null,
      actDue: false,
    );
  }

  void _pickActGap() {
    _actGap = Duration(milliseconds: 8000 + _random.nextInt(7000));
  }

  /// 插播一段。停在 P1 时先播 idleBack 再播它；正在播专属动作时等它播完。
  void play(PetClip clip) {
    if (!_available.contains(clip) || !_ticker.isActive) return;
    final cur = _current?.clip;
    if (cur == PetClip.idle || cur == PetClip.idleBack || cur == null) {
      // 待机中：立即切（idle 的首尾都是 P0，切换不跳）。
      _queued = null;
      _next = null;
      _nextClip = null;
      _startClip(clip);
      return;
    }
    _queued = clip;
    // 预取的下一段作废。
    _next = null;
    _nextClip = null;
  }

  PetClip? _decideNext() {
    final cur = _current?.clip;
    final q = _queued;
    if (q != null) {
      if (cur?.endsAtP1 ?? false) return PetClip.idleBack;
      _queued = null;
      return q;
    }
    return petNextIdle(
      random: _random,
      available: _available,
      current: cur,
      actDue: _now - _lastActAt >= _actGap,
      lastAct: _lastAct,
    );
  }

  Future<_Loaded?> _load(PetClip clip) async {
    try {
      final bytes = await widget.source.load(clip);
      final codec = await ui.instantiateImageCodec(bytes);
      return _Loaded(clip, codec);
    } catch (_) {
      return null;
    }
  }

  /// 解码好 [clip] 并显示它的第一帧。
  Future<void> _startClip(PetClip? clip) async {
    if (clip == null) return;
    _busy = true;
    final pending = _nextClip == clip ? _next : null;
    _next = null;
    _nextClip = null;
    final loaded = await (pending ?? _load(clip));
    if (_disposed || loaded == null) {
      _busy = false;
      return;
    }
    final old = _current;
    _current = loaded;
    _frameIndex = -1;
    if (old != null && !identical(old, loaded)) old.codec.dispose();
    if (PetClip.acts.contains(clip)) {
      _lastAct = clip;
      _lastActAt = _now;
      _pickActGap();
    }
    await _advance();
    if (!_disposed && _ticker.isActive && identical(_current, loaded)) {
      widget.onClipStart?.call(clip);
    }
    _busy = false;
    _prefetch();
  }

  void _prefetch() {
    if (_queued != null) return;
    final next = _decideNext();
    if (next == null) return;
    // 同一段（idle 再循环）直接重用当前 codec：它会自己回到第一帧。
    if (next == _current?.clip) {
      _nextClip = next;
      _next = Future.value(_current);
      return;
    }
    _nextClip = next;
    _next = _load(next);
  }

  Future<void> _advance() async {
    final cur = _current;
    if (cur == null) return;
    final ui.FrameInfo frame;
    try {
      frame = await cur.codec.getNextFrame();
    } catch (_) {
      return;
    }
    if (_disposed || !identical(cur, _current)) {
      frame.image.dispose();
      return;
    }
    _frameIndex++;
    final d = frame.duration == Duration.zero
        ? const Duration(milliseconds: 67)
        : frame.duration;
    var hold = Duration.zero;
    if (_frameIndex == cur.codec.frameCount - 1 && cur.clip.endsAtP1) {
      // 在 P1 停一会儿再回去。
      hold = Duration(milliseconds: 1000 + _random.nextInt(1000));
    }
    _nextAt = _now + d + hold;
    final old = _image;
    setState(() => _image = frame.image);
    old?.dispose();
  }

  void _onTick(Duration elapsed) {
    _now = elapsed;
    if (_busy || _current == null || elapsed < _nextAt) return;
    final cur = _current!;
    if (_frameIndex >= cur.codec.frameCount - 1) {
      final nextClip = _nextClip ?? _decideNext();
      if (nextClip == null) return;
      if (nextClip == cur.clip) {
        // 同一段再循环：codec 已经回到第一帧。
        _next = null;
        _nextClip = null;
        _frameIndex = -1;
        _busy = true;
        _advance().whenComplete(() {
          if (!_disposed && _ticker.isActive && identical(_current, cur)) {
            widget.onClipStart?.call(cur.clip);
          }
          _busy = false;
          _prefetch();
        });
        return;
      }
      unawaited(_startClip(nextClip));
      return;
    }
    _busy = true;
    _advance().whenComplete(() => _busy = false);
  }

  @override
  void dispose() {
    _disposed = true;
    widget.onClipStop?.call();
    _ticker.dispose();
    _image?.dispose();
    _current?.codec.dispose();
    unawaited(
      _next?.then((l) {
        if (l != null && !identical(l, _current)) l.codec.dispose();
      }),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null || !_ticker.isActive) return widget.still;
    return RawImage(
      image: image,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
  }
}
