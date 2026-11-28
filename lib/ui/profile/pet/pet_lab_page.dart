import 'package:flutter/material.dart';

import '../../../domain/cultivation.dart';
import '../../../domain/spirit_pet.dart';
import 'pet_rig.dart' show petSharedAsset;
import 'spirit_pet.dart';

/// 调试用：逐个查看卡卡的 37 个成长状态、四种心情和全部动作。
/// 只在 debug 构建里有入口（见境界主页右侧的按钮与 app.dart 的路由），
/// 文案不做本地化。
class PetLabPage extends StatefulWidget {
  const PetLabPage({super.key});

  @override
  State<PetLabPage> createState() => _PetLabPageState();
}

class _PetLabPageState extends State<PetLabPage> {
  PetStage _stage = PetStage.baby;
  int _level = 1;
  PetMood _mood = PetMood.happy;
  bool _skinned = true;
  final _petKey = GlobalKey<SpiritPetState>();

  PetGrowth get _growth => PetGrowth.preview(_stage, _level);

  @override
  Widget build(BuildContext context) {
    final growth = _growth;
    final effects = petEffectsFor(growth.stage, growth.stageLevel);
    final unlocked = petEffectsUnlockedAt(growth.stage, growth.stageLevel);
    final layered = _stage != PetStage.egg && _stage != PetStage.adult;
    final levelMax = _stage == PetStage.egg ? 9 : kCultivationLayers;

    return Scaffold(
      backgroundColor: kPetPaperColor,
      appBar: AppBar(
        backgroundColor: kPetPaperColor,
        foregroundColor: kPetInkColor,
        title: Text(
          growth.isEgg
              ? 'Pet lab · egg ${(growth.hatchProgress * 100).round()}%'
              : 'Pet lab · ${_stage.name} Lv.${growth.level}',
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
                SpiritPet(
                  key: _petKey,
                  growth: growth,
                  mood: _mood,
                  footFraction: 0.78,
                  skinned: _skinned,
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  width: 112,
                  height: 124,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: kPetInkColor.withValues(alpha: .3),
                      ),
                    ),
                    child: ClipRect(
                      child: ColoredBox(
                        color: kPetPaperColor,
                        child: SpiritPet(
                          key: ValueKey('card-${_stage.name}-$_level-$_mood'),
                          growth: growth,
                          mood: _mood,
                          mode: PetViewMode.card,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: Colors.white.withValues(alpha: .85),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                              _level = s == PetStage.egg ? 0 : 1;
                            }),
                          ),
                      ],
                    ),
                    if (_stage != PetStage.adult)
                      Row(
                        children: [
                          Text(_stage == PetStage.egg ? 'hatch' : 'Lv'),
                          Expanded(
                            child: Slider(
                              value: _level.toDouble(),
                              min: _stage == PetStage.egg ? 0 : 1,
                              max: levelMax.toDouble(),
                              divisions: _stage == PetStage.egg ? 9 : 8,
                              label: '$_level',
                              onChanged: (v) =>
                                  setState(() => _level = v.round()),
                            ),
                          ),
                        ],
                      ),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final m in PetMood.values)
                          ChoiceChip(
                            label: Text(m.name),
                            selected: m == _mood,
                            onSelected: (_) => setState(() => _mood = m),
                          ),
                        // 骨骼蒙皮（验证版，只有奶狐）对比旧的刚性部件。
                        FilterChip(
                          label: const Text('skinned'),
                          selected: _skinned,
                          onSelected: (v) => setState(() => _skinned = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final a in PetAction.values)
                          ActionChip(
                            label: Text(a.name),
                            onPressed: () => _petKey.currentState?.play(a),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      [
                        'effects: ${effects.map((e) => e.id).join(', ')}',
                        if (layered && unlocked.isNotEmpty)
                          'new at this level: '
                              '${unlocked.map((e) => e.id).join(', ')}',
                      ].join('\n'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
