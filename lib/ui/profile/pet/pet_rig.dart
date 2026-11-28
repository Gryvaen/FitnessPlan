import 'package:flutter/widgets.dart';

import '../../../domain/spirit_pet.dart';

part 'pet_rig_data.dart';

/// 卡卡素材目录（由 tool/pet_assets.py 生成）。
const kPetAssetDir = 'assets/cultivation/pet';

/// 宣纸底色与墨色（与天秤一致）。
const kPetPaperColor = Color(0xFFF5EFE5);
const kPetInkColor = Color(0xFF1B2A24);

String petLayerAsset(PetStage stage, String layer) =>
    '$kPetAssetDir/${stage.folder}/$layer.png';

String petFxAsset(PetStage stage, String name) =>
    '$kPetAssetDir/${stage.folder}/fx/$name.png';

String petSharedAsset(String name) => '$kPetAssetDir/shared/$name';

/// 一个可动部件。所有部件共用同一张画布（阶段的 [PetRig.rect]），
/// 只需要旋转支点（画布内的比例坐标）；身体没有支点。
class PetLayer {
  const PetLayer(this.name, {this.pivot});

  final String name;
  final Offset? pivot;

  String asset(PetStage stage) => petLayerAsset(stage, name);
}

/// 画布内的一个标记框（比例坐标）：中心 + 宽高。
class PetMark {
  const PetMark(this.center, this.size);

  final Offset center;
  final Size size;
}

class PetFace {
  const PetFace({required this.eyes, required this.mouth});

  /// 观者视角的左眼在前。
  final List<PetMark> eyes;
  final PetMark mouth;

  /// 两眼中点：头部位置的近似（花环、光轮、火星等特效围绕它）。
  Offset get head => Offset(
    (eyes.first.center.dx + eyes.last.center.dx) / 2,
    (eyes.first.center.dy + eyes.last.center.dy) / 2,
  );
}

class PetRig {
  const PetRig({required this.rect, required this.layers, required this.face});

  /// 本阶段画布在统一 1024² 设计空间里的位置（各阶段同一比例尺）。
  final Rect rect;

  /// 由后往前的绘制顺序。
  final List<PetLayer> layers;
  final PetFace face;

  PetLayer? layer(String name) {
    for (final l in layers) {
      if (l.name == name) return l;
    }
    return null;
  }

  /// 画布比例坐标 → 设计空间坐标。
  Offset toDesign(Offset fraction) => Offset(
    rect.left + fraction.dx * rect.width,
    rect.top + fraction.dy * rect.height,
  );
}

/// 蛋没有部件拆分：上下两半壳 + 裂纹光，共用一张画布。
class PetEggRig {
  const PetEggRig();

  Rect get rect => _kEggRect;

  /// 两半壳的分界（画布比例坐标），孵化时上半壳绕这里掀开。
  Offset get hinge => _kEggHinge;

  static const layers = ['shell_bottom', 'shell_top', 'glow'];
}

PetRig petRigOf(PetStage stage) {
  final rig = _kGeneratedRigs[stage];
  if (rig == null) {
    throw ArgumentError.value(stage, 'stage', 'egg has no part rig');
  }
  return rig;
}

const kPetEggRig = PetEggRig();

/// 某阶段在设计空间里的外框（蛋用蛋的画布）。
Rect petStageRect(PetStage stage) =>
    stage == PetStage.egg ? _kEggRect : petRigOf(stage).rect;
