import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/pet.dart';
import '../../l10n/app_localizations_ext.dart';
import '../../providers/app_providers.dart';
import '../theme/app_theme.dart';
import 'goal_theme.dart';
import 'pet_labels.dart';
import 'pet_view.dart';

String _kg(double v) =>
    v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

/// 「成长图鉴」：蛋 → 团子 → 奶狐 → 野崽 → 疾风 → 火尾，每个时期的门槛与
/// 9 级形象一览。已经长到的级显示形象，没到的显示墨色剪影；从宠物主页
/// 侧边「成长图鉴」进入。
class PetGuidePage extends ConsumerWidget {
  const PetGuidePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final growth = ref.watch(petGrowthProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.petGuideTitle)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.formPage,
          AppSpacing.compact,
          AppSpacing.formPage,
          listBottomInset(context, hasFab: false),
        ),
        children: [
          Text(
            l10n.petGuideIntro,
            style: theme.textTheme.bodyText?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          for (final stage in PetStage.values) ...[
            _StageCard(stage: stage, growth: growth),
            const SizedBox(height: AppSpacing.card),
          ],
          const SizedBox(height: AppSpacing.compact),
          Text.rich(
            TextSpan(
              style: theme.textTheme.meta?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.6,
              ),
              children: [
                TextSpan(
                  text: l10n.petGuideFootnoteTitle,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: l10n.petGuideFootnoteBody),
                const TextSpan(text: '\n'),
                TextSpan(text: l10n.petGuideFootnoteNote),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard({required this.stage, required this.growth});

  final PetStage stage;
  final PetGrowth growth;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final current = growth.stage == stage;
    final color = stage.textColor;

    final range = switch (stage) {
      PetStage.egg => l10n.petGuideHatchLine(formatKcal(kPetHatchKcal)),
      PetStage.adult => l10n.petGuideMaxRangeLine(_kg(stage.floorKg)),
      _ => l10n.petGuideRangeLine(
        _kg(stage.floorKg),
        _kg(stage.ceilKg),
        formatKcal(stage.perLevelKcal!),
      ),
    };
    final levels = stage.hasLevels ? kPetLevelsPerStage : 1;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.compact),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: current
              ? color.withValues(alpha: 0.55)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
          width: current ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                stage.label(l10n),
                style: theme.textTheme.rowTitle?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  range,
                  style: theme.textTheme.meta?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, c) {
              // 9 级排成一行放不下：每行 5 个。
              const perRow = 5;
              const gap = 6.0;
              final side = (c.maxWidth - gap * (perRow - 1)) / perRow;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var l = 1; l <= levels; l++)
                    _LevelTile(
                      stage: stage,
                      stageLevel: stage.isEgg ? 0 : l,
                      side: side,
                      growth: growth,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.stage,
    required this.stageLevel,
    required this.side,
    required this.growth,
  });

  final PetStage stage;
  final int stageLevel;
  final double side;
  final PetGrowth growth;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final level = stage.globalLevel(stageLevel);
    final isCurrent =
        growth.stage == stage &&
        (stage.isEgg || growth.stageLevel == stageLevel);
    // 已经长到（或正在）的级显示形象；蛋始终可见。
    final reached = stage.isEgg || (!growth.isEgg && growth.level >= level);
    final preview = PetGrowth.preview(stage, stageLevel);

    Widget art = PetView(growth: preview, mode: PetViewMode.card);
    if (!reached) {
      // 墨色剪影：只留轮廓。
      art = Opacity(
        opacity: 0.22,
        child: ColorFiltered(
          colorFilter: const ColorFilter.mode(kPetInkColor, BlendMode.srcIn),
          child: art,
        ),
      );
    }

    final caption = stage.isEgg
        ? l10n.petStageEgg
        : stage.isMax
        ? 'Lv.$kPetMaxLevel'
        : 'Lv.$level';
    final kg = stage.isEgg ? null : _kg(stage.levelFloorKg(stageLevel));

    return SizedBox(
      width: side,
      child: Column(
        children: [
          Container(
            width: side,
            height: side,
            decoration: BoxDecoration(
              color: kPetPaperColor,
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: isCurrent
                  ? Border.all(color: stage.textColor, width: 2)
                  : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: art,
          ),
          const SizedBox(height: 3),
          Text(
            isCurrent ? l10n.petGuideTagCurrent : caption,
            maxLines: 1,
            style: theme.textTheme.labelSmall?.copyWith(
              color: isCurrent
                  ? stage.textColor
                  : theme.colorScheme.onSurfaceVariant,
              fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          if (kg != null)
            Text(
              l10n.petGuideLevelKg(kg),
              maxLines: 1,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.7,
                ),
                fontSize: 10,
              ),
            ),
        ],
      ),
    );
  }
}
