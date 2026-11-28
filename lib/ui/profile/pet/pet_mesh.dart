part of 'pet_fx.dart';

/// 蒙皮渲染要直接拿 [ui.Image] 喂给 drawVertices：按路径解析并持有。
class PetImageSet {
  PetImageSet(this.paths);

  final List<String> paths;
  final Map<String, ImageInfo> _infos = {};
  final List<(ImageStream, ImageStreamListener)> _streams = [];

  bool get ready => _infos.length == paths.length;

  ui.Image? operator [](String path) => _infos[path]?.image;

  void resolve(ImageConfiguration config, VoidCallback onReady) {
    for (final path in paths) {
      final stream = AssetImage(path).resolve(config);
      late final ImageStreamListener listener;
      listener = ImageStreamListener((info, _) {
        _infos.remove(path)?.dispose();
        _infos[path] = info;
        if (ready) onReady();
      });
      stream.addListener(listener);
      _streams.add((stream, listener));
    }
  }

  void dispose() {
    for (final (stream, listener) in _streams) {
      stream.removeListener(listener);
    }
    _streams.clear();
    for (final info in _infos.values) {
      info.dispose();
    }
    _infos.clear();
  }
}

/// 某阶段蒙皮渲染需要的图：各部件 + 原画眼睛。
List<String> petMeshAssets(PetStage stage) => [
  for (final l in petRigOf(stage).layers) l.asset(stage),
  petLayerAsset(stage, 'eyes'),
];

/// 骨骼蒙皮版的卡卡：每层一次 drawVertices，脸和眼睛跟着头骨，尾火挂在尾尖。
class PetMeshView extends StatelessWidget {
  const PetMeshView({
    super.key,
    required this.ctx,
    required this.pose,
    required this.world,
    required this.images,
  });

  final PetFxContext ctx;
  final PetPose pose;
  final List<PetAffine> world;
  final PetImageSet images;

  @override
  Widget build(BuildContext context) {
    final box = ctx.box;
    return Positioned(
      left: box.left,
      top: box.top,
      width: box.width,
      height: box.height,
      child: IgnorePointer(
        child: CustomPaint(painter: _PetMeshPainter(ctx, pose, world, images)),
      ),
    );
  }
}

class _PetMeshPainter extends CustomPainter {
  _PetMeshPainter(this.c, this.pose, this.world, this.images);

  final PetFxContext c;
  final PetPose pose;
  final List<PetAffine> world;
  final PetImageSet images;

  @override
  void paint(Canvas canvas, Size size) {
    final rig = c.rig;
    final sk = petSkeletonOf(c.stage)!;
    final canvasSize = rig.rect.size;
    canvas.save();
    canvas.scale(size.width / canvasSize.width);

    for (final l in rig.layers) {
      final image = images[l.asset(c.stage)];
      if (image == null) continue;
      final attachTo = sk.attach[l.name];
      if (attachTo != null) {
        _paintFlame(canvas, l, image, world[sk.indexOf(attachTo)]);
        continue;
      }
      final mesh = petMeshOf(c.stage, l.name);
      if (mesh == null) {
        canvas.drawImage(image, Offset.zero, Paint());
      } else {
        _paintMesh(canvas, l, mesh, image, canvasSize);
      }
      if (l.name == 'body') {
        canvas.save();
        canvas.transform(world[sk.indexOf('head')].matrix4);
        final eyes = images[petLayerAsset(c.stage, 'eyes')];
        if (pose.eyes == PetEyes.art && eyes != null) {
          canvas.drawImage(
            eyes,
            Offset.zero,
            Paint()..filterQuality = FilterQuality.medium,
          );
        }
        _paintFace(
          canvas,
          canvasSize,
          rig.face,
          pose.eyes,
          pose.mouth,
          c.has('eyeGlint') && c.animated && _wave(c.t, 4.0) > 0.92,
        );
        canvas.restore();
      }
    }
    canvas.restore();
  }

  void _paintMesh(
    Canvas canvas,
    PetLayer l,
    PetMesh mesh,
    ui.Image image,
    Size canvasSize,
  ) {
    final vertices = ui.Vertices.raw(
      VertexMode.triangles,
      mesh.skin(world),
      textureCoordinates: mesh.rest,
      indices: mesh.indices,
    );
    final paint = Paint()
      ..shader = ImageShader(
        image,
        TileMode.clamp,
        TileMode.clamp,
        Matrix4.identity().storage,
        filterQuality: FilterQuality.medium,
      );

    // 耳尖染色（奶狐 Lv.14 樱粉 / 野崽耳内风青）：只染这一层。
    final tint = (l.name == 'ear_l' || l.name == 'ear_r')
        ? (c.has('earBlush') ? _sakura : (c.has('earInk') ? _wind : null))
        : null;
    if (tint == null) {
      canvas.drawVertices(vertices, BlendMode.srcOver, paint);
    } else {
      final sk = petSkeletonOf(c.stage)!;
      final root = sk.bones[sk.indexOf('${l.name}0')];
      final center = world[sk.indexOf(root.name)].apply(root.from);
      final bounds = Offset.zero & canvasSize;
      canvas.saveLayer(bounds, Paint());
      canvas.drawVertices(vertices, BlendMode.srcOver, paint);
      canvas.drawRect(
        bounds,
        Paint()
          ..blendMode = BlendMode.srcATop
          ..shader = ui.Gradient.radial(
            center,
            canvasSize.shortestSide * 0.42,
            [tint.withValues(alpha: 0), tint.withValues(alpha: 0.7)],
            const [0.45, 1],
          ),
      );
      canvas.restore();
    }
    vertices.dispose();
  }

  /// 尾火：刚性挂在尾尖骨上，再绕火根缩放；圆满 / 金焰时外圈描金。
  void _paintFlame(Canvas canvas, PetLayer l, ui.Image image, PetAffine m) {
    final size = c.rig.rect.size;
    final pv = l.pivot ?? const Offset(0.5, 0.5);
    final pivot = Offset(pv.dx * size.width, pv.dy * size.height);
    final scale = _flameScale(c) * pose.flame;
    canvas.save();
    canvas.transform(m.matrix4);
    canvas
      ..translate(pivot.dx, pivot.dy)
      ..scale(scale)
      ..translate(-pivot.dx, -pivot.dy);
    if (c.has('ghost') || c.has('goldFlame')) {
      final a = 0.45 + 0.4 * (c.animated ? _wave(c.t, 2.2) : 0.5);
      canvas.saveLayer(
        null,
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: size.width * 0.012,
            sigmaY: size.width * 0.012,
          )
          ..colorFilter = ColorFilter.mode(
            _gold.withValues(alpha: a),
            BlendMode.srcIn,
          ),
      );
      canvas.drawImage(image, Offset.zero, Paint());
      canvas.restore();
    }
    canvas.drawImage(
      image,
      Offset.zero,
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, _flameOpacity(c))
        ..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PetMeshPainter old) => true;
}
