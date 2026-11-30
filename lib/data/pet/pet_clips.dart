import 'dart:ui' show Rect;

import '../../domain/pet.dart';

part 'pet_clip_manifest.dart';

/// 卡卡的素材：每一级一张静态图（全部打进安装包），以及逐帧动画片段（见
/// tool/pet_clips.py）。所有图共用一张正方形画布，卡卡居中、脚底落在画布
/// 80% 高处，所以片段与静态图逐像素对齐。
const kPetAssetDir = 'assets/pet';

/// 画布上脚底的位置（高度比例）。
const kPetGroundFraction = 0.80;

/// 需要下载的片段挂在这个 release 标签下（Gitee / GitHub 同名）。素材有变化
/// 时换一个新标签，旧版本 App 仍能下载旧标签。
const kPetPackTag = 'pet-assets-v2';

/// 一个片段：帧数、总时长、文件字节数与 sha256；有音效的片段还带着可灵原片
/// 的声音（字节数, sha256）。
class PetClipInfo {
  const PetClipInfo(
    this.frames,
    this.ms,
    this.bytes,
    this.sha256, {
    this.audio,
  });

  final int frames;
  final int ms;
  final int bytes;
  final String sha256;
  final (int, String)? audio;

  Duration get duration => Duration(milliseconds: ms);
}

String _lv(int level) => 'lv${level.toString().padLeft(2, '0')}';

String petSharedAsset(String name) => '$kPetAssetDir/$name';

/// 某一级的静态图（标准姿势）。蛋和火尾各只有一张。
String petStillAsset(PetStage stage, int stageLevel) => switch (stage) {
  PetStage.egg => '$kPetAssetDir/egg/still.png',
  PetStage.adult => '$kPetAssetDir/adult/lv01/still.png',
  _ => '$kPetAssetDir/${stage.folder}/${_lv(stageLevel.clamp(1, 9))}/still.png',
};

const kPetEggGlowAsset = '$kPetAssetDir/egg/glow.png';

/// 升级时的一声磬（tool/pet_clips.py 合成）。
const kPetLevelUpSound = '$kPetAssetDir/level_up.m4a';

/// 卡卡画堂的环境声，无缝循环（可灵堂音，头尾交叉淡化）。
const kPetHallSound = '$kPetAssetDir/pet_hall.m4a';

/// 静态图里卡卡所占的区域（画布比例）。英雄卡和图鉴据此把卡卡裁到画面中央。
Rect petStillBox(PetStage stage, int stageLevel) {
  final key = switch (stage) {
    PetStage.egg => (stage, 0),
    PetStage.adult => (stage, 1),
    _ => (stage, stageLevel.clamp(1, 9)),
  };
  final b = _kStillBoxes[key] ?? (0.25, 0.3, 0.75, kPetGroundFraction);
  return Rect.fromLTRB(b.$1, b.$2, b.$3, b.$4);
}

/// 这一级做好了的片段（还没下载的也算）。
Map<PetClip, PetClipInfo> petClipsFor(PetStage stage, int stageLevel) =>
    _kStageClips[stage]?[stageLevel] ?? const {};

/// 这一级的片段是否打进了安装包（否则要下载）。
bool petClipsBundled(PetStage stage, int stageLevel) =>
    stage == PetStage.baby && _kBundledBabyLevels.contains(stageLevel);

/// 安装包里的片段路径。
String petClipAsset(PetStage stage, int stageLevel, PetClip clip) =>
    '$kPetAssetDir/${stage.folder}/${_lv(stageLevel)}/${clip.fileName}.webp';

/// 下载包里的文件名（release 资产名）。
String petPackFileName(PetStage stage, int stageLevel, PetClip clip) =>
    '${stage.folder}_${_lv(stageLevel)}_${clip.fileName}.webp';

/// 片段声音在下载包里的文件名。
String petPackAudioFileName(PetStage stage, int stageLevel, PetClip clip) =>
    '${stage.folder}_${_lv(stageLevel)}_${clip.fileName}.m4a';

/// 动画包里的一个文件（不在安装包里、需要下载的片段画面或声音）。
class PetPackFile {
  const PetPackFile(
    this.stage,
    this.level,
    this.clip,
    this.info, {
    this.audio = false,
  });

  final PetStage stage;
  final int level;
  final PetClip clip;
  final PetClipInfo info;

  /// 这是片段的声音（否则是画面）。
  final bool audio;

  String get fileName => audio
      ? petPackAudioFileName(stage, level, clip)
      : petPackFileName(stage, level, clip);

  int get bytes => audio ? info.audio!.$1 : info.bytes;

  String get sha256 => audio ? info.audio!.$2 : info.sha256;
}

/// 某个时期需要下载的全部文件（按级、按片段排好，声音紧跟画面）。
List<PetPackFile> petPackFiles(PetStage stage) => [
  for (var l = 1; l <= kPetLevelsPerStage; l++)
    if (!petClipsBundled(stage, l))
      for (final e in petClipsFor(stage, l).entries) ...[
        PetPackFile(stage, l, e.key, e.value),
        if (e.value.audio != null)
          PetPackFile(stage, l, e.key, e.value, audio: true),
      ],
];

/// 某个时期动画包的总字节数（0 = 这个时期还没有动画包）。
int petPackBytes(PetStage stage) =>
    petPackFiles(stage).fold(0, (s, f) => s + f.bytes);
