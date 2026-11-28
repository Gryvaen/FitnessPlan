import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/pet/pet_clips.dart';
import '../../domain/pet.dart';
import '../../providers/app_providers.dart';
import 'pet_clip_player.dart';
import 'pet_view.dart';

/// 调试用：逐个查看卡卡的 37 级和每一级的动画片段（还没下载的级会在这里
/// 触发下载）。只在 debug 构建里有入口（见宠物主页右侧的按钮与 app.dart
/// 的路由），文案不做本地化。
class PetLabPage extends ConsumerStatefulWidget {
  const PetLabPage({super.key});

  @override
  ConsumerState<PetLabPage> createState() => _PetLabPageState();
}

class _PetLabPageState extends ConsumerState<PetLabPage> {
  PetStage _stage = PetStage.baby;
  int _level = 1;
  final _playerKey = GlobalKey<PetClipPlayerState>();
  PetClip? _playing;

  PetGrowth get _growth => PetGrowth.preview(_stage, _level);

  static String _status(PetPackDownload d) => d.running
      ? ' · ${(d.progress * 100).round()}%'
      : d.failed
      ? ' · failed'
      : '';

  /// 下载整个时期的动画包（不问用户、不记同意）。
  void _fetch() => ref.read(petPackDownloadProvider.notifier).start([_stage]);

  @override
  Widget build(BuildContext context) {
    final growth = _growth;
    final clips = petClipsFor(_stage, _level);
    final source = ref.watch(petClipSourceProvider((_stage, _level))).value;
    final levelMax = _stage.hasLevels || _stage.isEgg ? 9 : 1;

    return Scaffold(
      backgroundColor: kPetPaperColor,
      appBar: AppBar(
        backgroundColor: kPetPaperColor,
        foregroundColor: kPetInkColor,
        title: Text(
          growth.isEgg
              ? 'Pet lab · egg ${(growth.hatchProgress * 100).round()}%'
              : 'Pet lab · ${_stage.name} Lv.${growth.level}'
                    '${_playing == null ? '' : ' · ${_playing!.name}'}',
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  petSharedAsset('background.jpg'),
                  fit: BoxFit.cover,
                ),
                PetView(
                  key: ValueKey((_stage, _level)),
                  growth: growth,
                  footFraction: 0.78,
                  playerKey: _playerKey,
                  onClipStart: (c) {
                    if (mounted) setState(() => _playing = c);
                  },
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final s in PetStage.values)
                        ChoiceChip(
                          label: Text(s.name),
                          selected: s == _stage,
                          onSelected: (_) => setState(() {
                            _stage = s;
                            _level = s.isEgg ? 0 : 1;
                          }),
                        ),
                    ],
                  ),
                  if (levelMax > 1)
                    Slider(
                      value: _level.toDouble().clamp(0, 9),
                      min: _stage.isEgg ? 0 : 1,
                      max: 9,
                      divisions: _stage.isEgg ? 9 : 8,
                      label: '$_level',
                      onChanged: (v) => setState(() => _level = v.round()),
                    ),
                  if (clips.isNotEmpty && source == null)
                    TextButton(
                      onPressed: _fetch,
                      child: Text(
                        'Download ${_stage.name} '
                        '(${(petPackBytes(_stage) / 1e6).toStringAsFixed(1)} MB)'
                        '${_status(ref.watch(petPackDownloadProvider))}',
                      ),
                    ),
                  if (source != null)
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final c in clips.keys)
                          ActionChip(
                            label: Text(c.name),
                            onPressed: () => _playerKey.currentState?.play(c),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
