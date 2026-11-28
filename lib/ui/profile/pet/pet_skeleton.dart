import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../../../domain/spirit_pet.dart';
import 'pet_pose.dart';

part 'pet_mesh_data.dart';

// 骨骼蒙皮：部件图铺三角网格（网格由 tool/pet_mesh.py 生成），顶点按权重
// 绑到骨头上，骨头一动图就像皮一样跟着弯，而不是整张图刚性旋转 / 缩放。
// 坐标一律是该阶段画布的像素（= 设计空间单位，见 PetRig.rect）。

/// 2D 仿射变换：(x, y) → (a·x + c·y + tx, b·x + d·y + ty)。
class PetAffine {
  const PetAffine(this.a, this.b, this.c, this.d, this.tx, this.ty);

  static const identity = PetAffine(1, 0, 0, 1, 0, 0);

  factory PetAffine.translation(Offset o) => PetAffine(1, 0, 0, 1, o.dx, o.dy);

  factory PetAffine.rotation(double r) {
    final cs = math.cos(r), sn = math.sin(r);
    return PetAffine(cs, sn, -sn, cs, 0, 0);
  }

  /// 沿 [angle] 方向缩放 [along]、垂直方向缩放 [across]。
  factory PetAffine.directionalScale(
    double angle,
    double along,
    double across,
  ) {
    if (along == 1 && across == 1) return identity;
    final cs = math.cos(angle), sn = math.sin(angle);
    // R(angle) · diag(along, across) · R(-angle)
    return PetAffine(
      along * cs * cs + across * sn * sn,
      (along - across) * cs * sn,
      (along - across) * cs * sn,
      along * sn * sn + across * cs * cs,
      0,
      0,
    );
  }

  final double a, b, c, d, tx, ty;

  PetAffine operator *(PetAffine o) => PetAffine(
    a * o.a + c * o.b,
    b * o.a + d * o.b,
    a * o.c + c * o.d,
    b * o.c + d * o.d,
    a * o.tx + c * o.ty + tx,
    b * o.tx + d * o.ty + ty,
  );

  Offset apply(Offset p) =>
      Offset(a * p.dx + c * p.dy + tx, b * p.dx + d * p.dy + ty);

  /// 列主序 4×4，给 Canvas.transform。
  Float64List get matrix4 => Float64List.fromList([
    a, b, 0, 0, //
    c, d, 0, 0,
    0, 0, 1, 0,
    tx, ty, 0, 1,
  ]);
}

/// 次级运动（弹簧）参数：身体加速 / 转动时，这根骨头因惯性滞后再荡回。
class PetJiggleSpec {
  const PetJiggleSpec({
    this.hz = 2.5,
    this.damping = 0.22,
    this.gain = 1,
    this.spin = 0.35,
    this.limit = 0.55,
  });

  /// 固有频率（越小越软、越拖）。
  final double hz;

  /// 阻尼比（越小荡得越久）。
  final double damping;

  /// 对线加速度（跳、落地、压扁）的响应。
  final double gain;

  /// 对自身转动加速度（甩尾、歪头）的抵抗：产生鞭梢效果。
  final double spin;

  /// 最大偏转（弧度）。
  final double limit;
}

class PetBone {
  const PetBone(this.name, this.from, this.to, {this.parent, this.jiggle});

  final String name;

  /// 静止姿态下的骨头起点（关节）与终点。
  final Offset from;
  final Offset to;
  final String? parent;
  final PetJiggleSpec? jiggle;

  double get restAngle => (to - from).direction;
  double get length => (to - from).distance;
}

/// 某一层怎样绑到骨头上。
sealed class PetSkin {
  const PetSkin(this.bones);

  final List<String> bones;
}

/// 按到骨头线段的距离分配权重（耳朵、尾巴这种细长部件）。
class PetNearestSkin extends PetSkin {
  const PetNearestSkin(super.bones, {this.softness = 10, this.power = 4});

  final double softness;
  final double power;
}

/// 按高度分带（身体）：自下而上 [bones]，[joints] 是相邻两骨的分界高度，
/// 在 ±[blend] 内平滑过渡。避免脸颊这类离两根骨头一样远的地方被撕开。
class PetBandSkin extends PetSkin {
  const PetBandSkin(super.bones, {required this.joints, this.blend = 30});

  final List<double> joints;
  final double blend;
}

class PetSkeleton {
  const PetSkeleton({
    required this.bones,
    required this.skins,
    required this.attach,
    required this.foot,
  });

  /// 父骨在前。
  final List<PetBone> bones;

  /// 蒙皮层 → 绑定方式。
  final Map<String, PetSkin> skins;

  /// 刚性挂件层 → 骨头（尾火挂在尾尖上）。
  final Map<String, String> attach;

  /// 整体平移 / 旋转的支点（脚底中点）。
  final Offset foot;

  int indexOf(String name) {
    for (var i = 0; i < bones.length; i++) {
      if (bones[i].name == name) return i;
    }
    throw ArgumentError.value(name, 'name', 'no such bone');
  }
}

/// 奶狐：坐姿。根骨（臀和脚）不动，脊椎压扁 / 呼吸，头绕脖子转，
/// 尾巴三节、耳朵各两节都带弹簧。
const _childSkeleton = PetSkeleton(
  foot: Offset(215, 364),
  bones: [
    PetBone('root', Offset(215, 368), Offset(215, 300)),
    PetBone('spine', Offset(215, 300), Offset(210, 195), parent: 'root'),
    PetBone('head', Offset(210, 195), Offset(205, 60), parent: 'spine'),
    PetBone(
      'tail0',
      Offset(330, 318),
      Offset(392, 292),
      parent: 'root',
      jiggle: PetJiggleSpec(hz: 2.0, gain: 0.3, spin: 0.25),
    ),
    PetBone(
      'tail1',
      Offset(392, 292),
      Offset(410, 250),
      parent: 'tail0',
      jiggle: PetJiggleSpec(hz: 2.4, gain: 0.4, spin: 0.35),
    ),
    PetBone(
      'tail2',
      Offset(410, 250),
      Offset(386, 203),
      parent: 'tail1',
      jiggle: PetJiggleSpec(hz: 2.8, gain: 0.45, spin: 0.45),
    ),
    PetBone(
      'ear_l0',
      Offset(152, 58),
      Offset(85, 128),
      parent: 'head',
      jiggle: PetJiggleSpec(hz: 2.6, gain: 0.25, spin: 0.3, limit: 0.3),
    ),
    PetBone(
      'ear_l1',
      Offset(85, 128),
      Offset(18, 212),
      parent: 'ear_l0',
      jiggle: PetJiggleSpec(hz: 3.0, gain: 0.4, spin: 0.5, limit: 0.4),
    ),
    PetBone(
      'ear_r0',
      Offset(190, 22),
      Offset(285, 58),
      parent: 'head',
      jiggle: PetJiggleSpec(hz: 2.6, gain: 0.25, spin: 0.3, limit: 0.3),
    ),
    PetBone(
      'ear_r1',
      Offset(285, 58),
      Offset(372, 108),
      parent: 'ear_r0',
      jiggle: PetJiggleSpec(hz: 3.0, gain: 0.4, spin: 0.5, limit: 0.4),
    ),
  ],
  skins: {
    'body': PetBandSkin(
      ['root', 'spine', 'head'],
      joints: [300, 192],
      blend: 34,
    ),
    'tail': PetNearestSkin(['tail0', 'tail1', 'tail2']),
    'ear_l': PetNearestSkin(['ear_l0', 'ear_l1'], softness: 16),
    'ear_r': PetNearestSkin(['ear_r0', 'ear_r1'], softness: 16),
  },
  attach: {'flame': 'tail2'},
);

const _kSkeletons = {PetStage.child: _childSkeleton};

/// 已做骨骼蒙皮的阶段（验证版只有奶狐）。
PetSkeleton? petSkeletonOf(PetStage stage) => _kSkeletons[stage];

// ── 一帧的骨骼姿态 ───────────────────────────────────────────────────────

class PetBonePose {
  const PetBonePose({this.angle = 0, this.along = 1, this.across = 1});

  /// 相对父骨的转角（弧度）。
  final double angle;

  /// 沿骨头 / 垂直骨头的缩放（压扁、呼吸）。
  final double along;
  final double across;
}

class PetSkeletonFrame {
  const PetSkeletonFrame({
    required this.offset,
    required this.rotation,
    required this.bones,
  });

  /// 整体位移（画布像素）与绕脚底的整体转角。
  final Offset offset;
  final double rotation;
  final Map<String, PetBonePose> bones;
}

/// 把 [PetPose]（整体 + 尾 / 耳角度）翻译成骨骼姿态：
/// - 压扁 / 呼吸只作用在脊椎（体积大致守恒：变矮就变宽），头和脚基本不变形；
/// - 整体转角分摊到根、脊椎、头，弯成弧线而不是一块板；
/// - 尾巴、耳朵每往外一节取更早一点的姿态，形成从根到梢的波。
PetSkeletonFrame petDriveSkeleton(
  PetPose Function(double time) poseAt,
  double t, {
  required double canvasHeight,
  bool idleLook = true,
}) {
  final p = poseAt(t);
  final sq = p.scaleY - 1;
  final wx = p.scaleX.abs() - 1;
  double tailAt(double lag) => lag == 0 ? p.tail : poseAt(t - lag).tail;
  final earLag = poseAt(t - 0.09);
  final look = idleLook
      ? 0.035 * math.sin(2 * math.pi * t / 7.3) +
            0.02 * math.sin(2 * math.pi * t / 3.1 + 1.3)
      : 0.0;

  return PetSkeletonFrame(
    offset: Offset(p.dx, p.dy) * canvasHeight,
    rotation: 0.45 * p.rotation,
    bones: {
      'root': PetBonePose(along: 1 + 0.3 * sq, across: 1 + 0.5 * wx),
      'spine': PetBonePose(
        angle: 0.25 * p.rotation,
        along: 1 + 1.4 * sq,
        across: 1 + 1.3 * wx,
      ),
      'head': PetBonePose(
        angle: 0.3 * p.rotation + look,
        along: 1 + 0.4 * sq,
        across: 1 + 0.4 * wx,
      ),
      'tail0': PetBonePose(angle: 0.55 * tailAt(0)),
      'tail1': PetBonePose(angle: 0.4 * tailAt(0.09)),
      'tail2': PetBonePose(angle: 0.35 * tailAt(0.18)),
      'ear_l0': PetBonePose(angle: 0.7 * p.earL),
      'ear_l1': PetBonePose(angle: 0.5 * earLag.earL),
      'ear_r0': PetBonePose(angle: 0.7 * p.earR),
      'ear_r1': PetBonePose(angle: 0.5 * earLag.earR),
    },
  );
}

/// 解算每根骨头的世界变换（静止姿态 → 当前姿态）。子骨跟随父骨的位置与
/// 转角，但不继承父骨的缩放（脊椎压扁时头不跟着扁）。[extra] 是弹簧偏转。
List<PetAffine> petSolveSkeleton(
  PetSkeleton sk,
  PetSkeletonFrame frame, [
  Map<String, double>? extra,
]) {
  final n = sk.bones.length;
  final world = List<PetAffine>.filled(n, PetAffine.identity);
  final angles = List<double>.filled(n, 0);
  final global =
      PetAffine.translation(sk.foot + frame.offset) *
      PetAffine.rotation(frame.rotation) *
      PetAffine.translation(-sk.foot);
  for (var i = 0; i < n; i++) {
    final bone = sk.bones[i];
    final pose = frame.bones[bone.name] ?? const PetBonePose();
    final pi = bone.parent == null ? -1 : sk.indexOf(bone.parent!);
    final parent = pi < 0 ? global : world[pi];
    final parentAngle = pi < 0 ? frame.rotation : angles[pi];
    final angle = parentAngle + pose.angle + (extra?[bone.name] ?? 0);
    final head = parent.apply(bone.from);
    world[i] =
        PetAffine.translation(head) *
        PetAffine.rotation(angle) *
        PetAffine.directionalScale(bone.restAngle, pose.along, pose.across) *
        PetAffine.translation(-bone.from);
    angles[i] = angle;
  }
  return world;
}

// ── 弹簧次级运动 ─────────────────────────────────────────────────────────

/// 尾巴、耳朵的惯性：每根带 [PetJiggleSpec] 的骨头有一个角度弹簧，由骨头
/// 关节的加速度（跳起、落地、被压扁）和自身转动的角加速度驱动。
/// 加速度用目标姿态在 t±h 处的差分算，和帧率无关、没有噪声。
class PetJiggle {
  PetJiggle(this.skeleton);

  static const _maxDrive = 260.0;

  final PetSkeleton skeleton;
  final Map<String, double> _phi = {};
  final Map<String, double> _vel = {};

  Map<String, double> get offsets => _phi;

  void reset() {
    _phi.clear();
    _vel.clear();
  }

  /// 推进 [dt] 秒；[frameAt] 给出任意时刻的目标骨骼姿态。
  void step(double t, double dt, PetSkeletonFrame Function(double) frameAt) {
    if (dt <= 0) return;
    dt = math.min(dt, 1 / 20);
    const h = 1 / 60;
    final before = petSolveSkeleton(skeleton, frameAt(t - h), _phi);
    final now = petSolveSkeleton(skeleton, frameAt(t), _phi);
    final after = petSolveSkeleton(skeleton, frameAt(t + h), _phi);

    final drive = <String, double>{};
    for (var i = 0; i < skeleton.bones.length; i++) {
      final bone = skeleton.bones[i];
      final spec = bone.jiggle;
      if (spec == null) continue;
      Offset joint(List<PetAffine> w) => w[i].apply(bone.from);
      double heading(List<PetAffine> w) =>
          (w[i].apply(bone.to) - w[i].apply(bone.from)).direction;
      final accel = (joint(after) - joint(now) * 2 + joint(before)) / (h * h);
      final a0 = heading(before), a1 = heading(now), a2 = heading(after);
      final spinAccel = (_wrap(a2 - a1) - _wrap(a1 - a0)) / (h * h);
      final dir = Offset(math.cos(a1), math.sin(a1));
      // 关节加速时，骨头因惯性受到 -accel 的力；叉乘给出转动方向。
      final torque = (dir.dx * -accel.dy - dir.dy * -accel.dx) / bone.length;
      // 落地这类尖点的加速度近似冲激，限幅免得一下甩到底。
      drive[bone.name] = (spec.gain * torque - spec.spin * spinAccel).clamp(
        -_maxDrive,
        _maxDrive,
      );
    }

    final steps = (dt * 240).ceil();
    final sh = dt / steps;
    for (final bone in skeleton.bones) {
      final spec = bone.jiggle;
      if (spec == null) continue;
      final w = 2 * math.pi * spec.hz;
      var phi = _phi[bone.name] ?? 0;
      var vel = _vel[bone.name] ?? 0;
      final f = drive[bone.name]!;
      for (var s = 0; s < steps; s++) {
        vel += (-w * w * phi - 2 * spec.damping * w * vel + f) * sh;
        phi += vel * sh;
      }
      if (phi.abs() > spec.limit) {
        phi = phi.sign * spec.limit;
        vel = 0;
      }
      _phi[bone.name] = phi;
      _vel[bone.name] = vel;
    }
  }

  static double _wrap(double a) {
    while (a > math.pi) {
      a -= 2 * math.pi;
    }
    while (a < -math.pi) {
      a += 2 * math.pi;
    }
    return a;
  }
}

// ── 网格 ─────────────────────────────────────────────────────────────────

class PetMesh {
  PetMesh._(this.rest, this.indices, this.bones, this.weights);

  /// 静止顶点（也是贴图坐标）：x0, y0, x1, y1, …
  final Float32List rest;
  final Uint16List indices;

  /// 每个顶点 3 个影响骨（骨架里的下标）与权重。
  final Int32List bones;
  final Float32List weights;

  int get vertexCount => rest.length ~/ 2;

  /// 线性混合蒙皮。
  Float32List skin(List<PetAffine> world) {
    final out = Float32List(rest.length);
    for (var v = 0; v < vertexCount; v++) {
      final x = rest[2 * v], y = rest[2 * v + 1];
      var sx = 0.0, sy = 0.0;
      for (var k = 0; k < 3; k++) {
        final w = weights[3 * v + k];
        if (w == 0) continue;
        final m = world[bones[3 * v + k]];
        sx += w * (m.a * x + m.c * y + m.tx);
        sy += w * (m.b * x + m.d * y + m.ty);
      }
      out[2 * v] = sx;
      out[2 * v + 1] = sy;
    }
    return out;
  }
}

final _meshCache = <(PetStage, String), PetMesh?>{};

/// 某阶段某层的网格（没有网格数据或没有蒙皮绑定时为 null）。
PetMesh? petMeshOf(PetStage stage, String layer) =>
    _meshCache.putIfAbsent((stage, layer), () {
      final sk = petSkeletonOf(stage);
      final grid = _kMeshGrids[stage]?[layer];
      final skin = sk?.skins[layer];
      if (sk == null || grid == null || skin == null) return null;
      return _buildMesh(sk, grid, _kMeshCell.toDouble(), skin);
    });

PetMesh _buildMesh(
  PetSkeleton sk,
  List<String> grid,
  double cell,
  PetSkin skin,
) {
  final rows = grid.length, cols = grid.first.length;
  final ids = <int, int>{};
  final rest = <double>[];
  int vertex(int gx, int gy) => ids.putIfAbsent(gy * (cols + 1) + gx, () {
    rest
      ..add(gx * cell)
      ..add(gy * cell);
    return rest.length ~/ 2 - 1;
  });
  final indices = <int>[];
  for (var y = 0; y < rows; y++) {
    for (var x = 0; x < cols; x++) {
      if (grid[y].codeUnitAt(x) != 0x23) continue; // '#'
      final a = vertex(x, y), b = vertex(x + 1, y);
      final c = vertex(x, y + 1), d = vertex(x + 1, y + 1);
      indices.addAll([a, b, d, a, d, c]);
    }
  }

  final boneIdx = [for (final n in skin.bones) sk.indexOf(n)];
  final n = rest.length ~/ 2;
  final bones = Int32List(n * 3);
  final weights = Float32List(n * 3);
  for (var v = 0; v < n; v++) {
    final p = Offset(rest[2 * v], rest[2 * v + 1]);
    final w = switch (skin) {
      PetNearestSkin() => [
        for (final i in boneIdx)
          1 /
              math.pow(
                _segmentDistance(p, sk.bones[i].from, sk.bones[i].to) +
                    skin.softness,
                skin.power,
              ),
      ],
      PetBandSkin() => _bandWeights(p.dy, skin),
    };
    // 取最大的 3 个并归一化。
    final order = List.generate(w.length, (i) => i)
      ..sort((a, b) => w[b].compareTo(w[a]));
    final top = order.take(3).toList();
    final sum = top.fold<double>(0, (s, i) => s + w[i]);
    for (var k = 0; k < top.length; k++) {
      bones[3 * v + k] = boneIdx[top[k]];
      weights[3 * v + k] = sum == 0 ? (k == 0 ? 1 : 0) : w[top[k]] / sum;
    }
  }
  return PetMesh._(
    Float32List.fromList(rest),
    Uint16List.fromList(indices),
    bones,
    weights,
  );
}

List<double> _bandWeights(double y, PetBandSkin skin) {
  double smooth(double x) {
    final k = x.clamp(0.0, 1.0);
    return k * k * (3 - 2 * k);
  }

  // above[j]：在第 j 个分界之上的程度（y 越小越靠上）。
  final above = [
    for (final j in skin.joints) smooth((j - y) / (2 * skin.blend) + 0.5),
  ];
  final n = skin.bones.length;
  return [
    for (var i = 0; i < n; i++)
      (i == 0 ? 1.0 : above[i - 1]) - (i == n - 1 ? 0.0 : above[i]),
  ];
}

double _segmentDistance(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
  final t = len2 == 0
      ? 0.0
      : (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len2).clamp(0.0, 1.0);
  return (p - (a + ab * t)).distance;
}
