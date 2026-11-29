import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// 一次性的动画片段（画轴展开），由外部的时间线驱动。
///
/// 不走 [Image.asset]：`imageCache` 会把同一路径的动画播放器缓存下来，
/// 播完一次就停在最后一帧，第二次进页面就不再展开了。这里每个实例自己
/// 建解码器，从第一帧开始；边播边解，只在内存里留几帧。
class ScrollClipPlayer extends ChangeNotifier {
  ScrollClipPlayer(this.asset, {AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  final String asset;
  final AssetBundle _bundle;

  /// 播放头前面最多解好几帧。
  static const int _ahead = 3;

  ui.Codec? _codec;
  int _frameCount = 0;
  final Map<int, ui.Image> _frames = {};
  int _decoded = -1;
  int _base = 0;
  bool _decoding = false;
  bool _disposed = false;

  int get frameCount => _frameCount;

  /// 首帧已解好，可以开始播。
  bool get ready => _decoded >= 0;

  /// 读素材、建解码器、预解前几帧。
  Future<void> load() async {
    final data = await _bundle.load(asset);
    if (_disposed) return;
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    if (_disposed) {
      codec.dispose();
      return;
    }
    _codec = codec;
    _frameCount = codec.frameCount;
    await _fill();
  }

  /// 播放头移到 [progress]（0–1）：丢掉已经播过的帧，往前多解几帧。
  void seek(double progress) {
    if (_frameCount == 0) return;
    final base = _position(progress).floor();
    if (base != _base) {
      _base = base;
      // 留着最新解好的那帧：解码落后时还得先显示它。
      final keep = _latestAtOrBefore(base);
      _frames.removeWhere((i, image) {
        if (i >= base || i == keep) return false;
        image.dispose();
        return true;
      });
    }
    unawaited(_fill());
  }

  /// 进度 [progress] 对应的两帧和它们之间的混合比例。解码赶不上时返回
  /// 已解好的最新一帧（`b` 为空）。
  ({ui.Image? a, ui.Image? b, double t}) frameAt(double progress) {
    if (_frameCount == 0) return (a: null, b: null, t: 0);
    final pos = _position(progress);
    final i = pos.floor();
    final a = _frames[i];
    if (a == null) {
      final latest = _latestAtOrBefore(i);
      return (a: latest == null ? null : _frames[latest], b: null, t: 0);
    }
    return (a: a, b: _frames[i + 1], t: pos - i);
  }

  double _position(double progress) =>
      progress.clamp(0.0, 1.0) * (_frameCount - 1);

  int? _latestAtOrBefore(int index) {
    int? best;
    for (final i in _frames.keys) {
      if (i <= index && (best == null || i > best)) best = i;
    }
    return best;
  }

  Future<void> _fill() async {
    final codec = _codec;
    if (codec == null || _decoding) return;
    _decoding = true;
    try {
      while (!_disposed &&
          _decoded < _frameCount - 1 &&
          _decoded < _base + _ahead) {
        final info = await codec.getNextFrame();
        if (_disposed) {
          info.image.dispose();
          return;
        }
        _decoded++;
        _frames[_decoded] = info.image;
        // 解码落后于播放头：只留最新解好的这一帧。
        if (_decoded < _base) {
          _frames.removeWhere((i, image) {
            if (i >= _decoded) return false;
            image.dispose();
            return true;
          });
        }
        notifyListeners();
      }
    } finally {
      _decoding = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final image in _frames.values) {
      image.dispose();
    }
    _frames.clear();
    _codec?.dispose();
    _codec = null;
    super.dispose();
  }
}

/// 画 [player] 在 [progress] 处的样子：相邻两帧交叉淡化，屏幕按 60/120Hz
/// 刷新时也是连续的。用 plus 叠加，透明的边缘不会留下残影。
class ScrollClipPainter extends CustomPainter {
  ScrollClipPainter({required this.player, required this.progress})
    : super(repaint: player);

  final ScrollClipPlayer player;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final (:a, :b, :t) = player.frameAt(progress);
    if (a == null) return;
    final dst = Offset.zero & size;
    Rect src(ui.Image image) =>
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    if (b == null || t < 0.02) {
      canvas.drawImageRect(
        a,
        src(a),
        dst,
        Paint()..filterQuality = FilterQuality.medium,
      );
      return;
    }
    canvas.saveLayer(dst, Paint());
    canvas.drawImageRect(
      a,
      src(a),
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, 1 - t),
    );
    canvas.drawImageRect(
      b,
      src(b),
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, t)
        ..blendMode = BlendMode.plus,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(ScrollClipPainter old) =>
      old.player != player || old.progress != progress;
}
