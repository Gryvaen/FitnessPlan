import 'package:flutter_test/flutter_test.dart';

import 'package:diet/domain/pet_growth.dart';

void main() {
  group('computePetGrowth', () {
    test('stays an egg until the hatch threshold', () {
      final egg = computePetGrowth(0);
      expect(egg.stage, PetStage.egg);
      expect(egg.level, 0);
      expect(egg.hatchProgress, 0);
      expect(egg.kcalToNextLevel, kPetHatchKcal);

      final half = computePetGrowth(kPetHatchKcal / 2 / kKcalPerKg);
      expect(half.isEgg, isTrue);
      expect(half.hatchProgress, closeTo(0.5, 1e-9));
      expect(half.kcalToNextLevel, closeTo(kPetHatchKcal / 2, 1e-6));

      final hatched = computePetGrowth(kPetHatchKcal / kKcalPerKg);
      expect(hatched.stage, PetStage.baby);
      expect(hatched.level, 1);
      expect(hatched.hatchProgress, 1);
    });

    test('negative kg clamps to an empty egg', () {
      final g = computePetGrowth(-2);
      expect(g.kgLost, 0);
      expect(g.isEgg, isTrue);
    });

    test('stage thresholds 3 / 10 / 20 / 40 kg; levels run 1–37', () {
      final cases = {
        0.2: (PetStage.baby, 1),
        3.001: (PetStage.child, 10),
        10.001: (PetStage.teen, 19),
        20.001: (PetStage.youth, 28),
        40.0: (PetStage.adult, kPetMaxLevel),
      };
      for (final MapEntry(key: kg, value: (stage, level)) in cases.entries) {
        final g = computePetGrowth(kg);
        expect(g.stage, stage, reason: '$kg kg');
        expect(g.level, level, reason: '$kg kg');
      }
    });

    test('levels split a stage evenly; kcal to the next level and stage', () {
      // 团子 0–3 kg: each level is 1/3 kg.
      final g = computePetGrowth(0.5);
      expect(g.stage, PetStage.baby);
      expect(g.stageLevel, 2);
      expect(g.levelProgress, closeTo(0.5, 1e-9));
      expect(g.kcalToNextLevel, closeTo(kKcalPerKg / 6, 1e-6));
      expect(g.kcalToNextStage, closeTo(2.5 * kKcalPerKg, 1e-6));
    });

    test('the last level of a stage is complete; adult is max', () {
      final g = computePetGrowth(9.99);
      expect(g.stage, PetStage.child);
      expect(g.stageLevel, 9);
      expect(g.level, 18);
      expect(g.isStageComplete, isTrue);

      final adult = computePetGrowth(55);
      expect(adult.isMax, isTrue);
      expect(adult.level, kPetMaxLevel);
      expect(adult.kcalToNextLevel, isNull);
      expect(adult.kcalToNextStage, isNull);
      expect(adult.isStageComplete, isFalse);
    });

    test('preview matches real growth for every level', () {
      for (final stage in PetStage.values) {
        final levels = stage.hasLevels ? kPetLevelsPerStage : 1;
        for (var l = 1; l <= levels; l++) {
          final g = PetGrowth.preview(stage, stage.isEgg ? 0 : l);
          expect(g.stage, stage);
          if (stage.hasLevels) {
            expect(g.stageLevel, l);
            expect(g.level, (stage.index - 1) * kPetLevelsPerStage + l);
          }
        }
      }
    });
  });

  test('steps convert at 0.04 kcal each', () {
    expect(stepsToKcal(10000), closeTo(400, 1e-9));
  });

  ({DateTime date, double weightKg}) log(int y, int m, int d, double kg) =>
      (date: DateTime(y, m, d), weightKg: kg);

  group('petKgLostFromLogs', () {
    test('full history when since is null', () {
      final logs = [
        log(2026, 1, 1, 80),
        log(2026, 2, 1, 78),
        log(2026, 3, 1, 75),
      ];
      expect(petKgLostFromLogs(logs: logs, since: null), 5);
    });

    test('ignores weight loss before new standard', () {
      final logs = [
        log(2026, 1, 1, 80),
        log(2026, 2, 1, 70), // 10 kg lost before switch
        log(2026, 3, 1, 70), // baseline at switch
        log(2026, 4, 1, 68), // 2 kg after switch
      ];
      expect(petKgLostFromLogs(logs: logs, since: DateTime(2026, 3, 1)), 2);
    });

    test('uses last log on or before since as baseline', () {
      final logs = [
        log(2026, 1, 1, 80),
        log(2026, 2, 28, 79),
        log(2026, 4, 1, 76),
      ];
      // since = Mar 1, baseline = Feb 28 @ 79
      expect(petKgLostFromLogs(logs: logs, since: DateTime(2026, 3, 1)), 3);
    });

    test('returns 0 when only one point after since', () {
      final logs = [log(2026, 1, 1, 80), log(2026, 3, 1, 70)];
      expect(petKgLostFromLogs(logs: logs, since: DateTime(2026, 3, 1)), 0);
    });
  });
}
