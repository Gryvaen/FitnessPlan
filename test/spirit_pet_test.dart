import 'dart:math' as math;

import 'package:diet/domain/cultivation.dart';
import 'package:diet/domain/spirit_pet.dart';
import 'package:flutter_test/flutter_test.dart';

PetGrowth _growthAtKcal(double kcal) =>
    PetGrowth.fromProgress(computeCultivationProgress(kcal / kKcalPerKg));

/// 特效的「指纹」：id + 已解锁档位，用来判断两层是否真的不同。
Set<String> _signature(PetStage stage, int level) => {
  for (final e in petEffectsFor(stage, level))
    '${e.id}#${petEffectTier(stage, level, e.id)}',
};

void main() {
  group('growth', () {
    test('stays an egg until the hatch threshold', () {
      final egg = _growthAtKcal(0);
      expect(egg.stage, PetStage.egg);
      expect(egg.level, 0);
      expect(egg.hatchProgress, 0);

      final half = _growthAtKcal(kPetHatchKcal / 2);
      expect(half.stage, PetStage.egg);
      expect(half.hatchProgress, closeTo(0.5, 1e-9));

      final hatched = _growthAtKcal(kPetHatchKcal);
      expect(hatched.stage, PetStage.baby);
      expect(hatched.level, 1);
      expect(hatched.hatchProgress, 1);
    });

    test('realms map to stages and levels run 1–37', () {
      final cases = {
        CultivationRealm.qiRefining: (PetStage.baby, 1),
        CultivationRealm.foundation: (PetStage.child, 10),
        CultivationRealm.coreFormation: (PetStage.teen, 19),
        CultivationRealm.nascentSoul: (PetStage.youth, 28),
        CultivationRealm.divineTransformation: (PetStage.adult, kPetMaxLevel),
      };
      for (final MapEntry(key: realm, value: (stage, level)) in cases.entries) {
        // A hair past the realm floor (qiRefining: past the hatch threshold).
        final kg = realm == CultivationRealm.qiRefining
            ? kPetHatchKcal / kKcalPerKg
            : realm.floorKg + 0.001;
        final g = PetGrowth.fromProgress(computeCultivationProgress(kg));
        expect(g.stage, stage, reason: '$realm');
        expect(g.level, level, reason: '$realm');
      }
    });

    test('the last layer of a stage is a completed stage; adult is max', () {
      final g = PetGrowth.fromProgress(computeCultivationProgress(9.99));
      expect(g.stage, PetStage.child);
      expect(g.stageLevel, 9);
      expect(g.level, 18);
      expect(g.isStageComplete, isTrue);

      final adult = PetGrowth.fromProgress(computeCultivationProgress(55));
      expect(adult.level, kPetMaxLevel);
      expect(adult.isStageComplete, isFalse);
    });

    test('preview growth matches real growth for every level', () {
      for (final stage in [
        PetStage.baby,
        PetStage.child,
        PetStage.teen,
        PetStage.youth,
      ]) {
        for (var l = 1; l <= kCultivationLayers; l++) {
          final g = PetGrowth.preview(stage, l);
          expect(g.level, (stage.index - 1) * kCultivationLayers + l);
        }
      }
    });
  });

  group('level effects', () {
    const layered = [
      PetStage.baby,
      PetStage.child,
      PetStage.teen,
      PetStage.youth,
    ];

    test('each layered stage defines exactly 9 levels with a ghost at 9', () {
      for (final stage in layered) {
        final levels = {for (final e in kPetLevelEffects[stage]!) e.minLevel};
        expect(levels, {1, 2, 3, 4, 5, 6, 7, 8, 9}, reason: '$stage');
        expect(
          petEffectsUnlockedAt(stage, 9).map((e) => e.id),
          contains('ghost'),
        );
      }
    });

    test('effects stack: level N keeps everything from level N-1', () {
      for (final stage in layered) {
        for (var l = 2; l <= kCultivationLayers; l++) {
          final prev = petEffectsFor(stage, l - 1).map((e) => e.id).toSet();
          final now = petEffectsFor(stage, l).map((e) => e.id).toSet();
          expect(now.containsAll(prev), isTrue, reason: '$stage Lv.$l');
        }
      }
    });

    test('every level adds something new', () {
      for (final stage in layered) {
        for (var l = 2; l <= kCultivationLayers; l++) {
          expect(
            _signature(stage, l),
            isNot(equals(_signature(stage, l - 1))),
            reason: '$stage Lv.$l',
          );
        }
      }
    });

    test('repeated ids upgrade their tier instead of duplicating', () {
      expect(petEffectTier(PetStage.baby, 2, 'fireflies'), 1);
      expect(petEffectTier(PetStage.baby, 3, 'fireflies'), 2);
      expect(
        petEffectsFor(PetStage.baby, 9).where((e) => e.id == 'fireflies'),
        hasLength(1),
      );
    });

    test('stages use different effect themes', () {
      final themes = [
        for (final stage in layered)
          petEffectsFor(stage, 9).map((e) => e.id).toSet()..remove('ghost'),
      ];
      for (var i = 0; i < themes.length; i++) {
        for (var j = i + 1; j < themes.length; j++) {
          expect(themes[i].intersection(themes[j]), isEmpty);
        }
      }
    });

    test('adult shows its full set at once', () {
      expect(petEffectsFor(PetStage.adult, 9), hasLength(6));
      expect(petEffectsFor(PetStage.egg, 0), isEmpty);
    });
  });

  group('mood', () {
    test('cheat or a negative day mopes, quiet day or late night sleeps', () {
      expect(
        petMoodFor(todayKcal: 800, cheatToday: true, hour: 12),
        PetMood.low,
      );
      expect(
        petMoodFor(todayKcal: -50, cheatToday: false, hour: 12),
        PetMood.low,
      );
      expect(
        petMoodFor(todayKcal: 0, cheatToday: false, hour: 12),
        PetMood.sleepy,
      );
      expect(
        petMoodFor(todayKcal: 500, cheatToday: false, hour: 23),
        PetMood.sleepy,
      );
      expect(
        petMoodFor(todayKcal: 500, cheatToday: false, hour: 9),
        PetMood.happy,
      );
      expect(
        petMoodFor(todayKcal: 120, cheatToday: false, hour: 9),
        PetMood.normal,
      );
    });
  });

  group('actions', () {
    test('an egg only wobbles', () {
      final r = math.Random(1);
      for (var i = 0; i < 20; i++) {
        expect(
          pickPetAction(random: r, stage: PetStage.egg, mood: PetMood.happy),
          PetAction.wobble,
        );
      }
    });

    test('never repeats the previous action when there is a choice', () {
      final r = math.Random(7);
      for (final stage in PetStage.values.skip(1)) {
        for (final mood in PetMood.values) {
          var last = pickPetAction(random: r, stage: stage, mood: mood);
          for (var i = 0; i < 30; i++) {
            final next = pickPetAction(
              random: r,
              stage: stage,
              mood: mood,
              last: last,
            );
            expect(next, isNot(last), reason: '$stage $mood');
            last = next;
          }
        }
      }
    });

    test('stage-specific moves stay with their stage', () {
      final r = math.Random(3);
      final seen = <PetAction>{};
      for (var i = 0; i < 300; i++) {
        seen.add(
          pickPetAction(random: r, stage: PetStage.baby, mood: PetMood.happy),
        );
      }
      expect(seen, isNot(contains(PetAction.pounce)));
      expect(seen, isNot(contains(PetAction.trot)));
      expect(seen, isNot(contains(PetAction.chaseTail)));

      seen.clear();
      for (var i = 0; i < 300; i++) {
        seen.add(
          pickPetAction(random: r, stage: PetStage.teen, mood: PetMood.happy),
        );
      }
      expect(seen, contains(PetAction.pounce));
    });

    test('a low mood picks low-mood actions', () {
      final r = math.Random(5);
      for (var i = 0; i < 50; i++) {
        expect(
          pickPetAction(random: r, stage: PetStage.child, mood: PetMood.low),
          anyOf(PetAction.burp, PetAction.mope),
        );
      }
    });
  });

  group('entry action', () {
    final baby = PetGrowth.preview(PetStage.baby, 3);

    test('the first visit of a day with kcal banked is a meal', () {
      expect(
        petEntryAction(
          random: math.Random(1),
          growth: baby,
          mood: PetMood.happy,
          todayKcal: 420,
          fedToday: false,
        ),
        PetAction.eat,
      );
    });

    test('no second meal the same day, and nothing to eat yet', () {
      for (final (fed, kcal) in [(true, 420.0), (false, 0.0), (false, -80.0)]) {
        expect(
          petEntryAction(
            random: math.Random(1),
            growth: baby,
            mood: PetMood.normal,
            todayKcal: kcal,
            fedToday: fed,
          ),
          isNot(PetAction.eat),
        );
      }
    });

    test('an egg never eats', () {
      expect(
        petEntryAction(
          random: math.Random(1),
          growth: PetGrowth.preview(PetStage.egg, 3),
          mood: PetMood.happy,
          todayKcal: 500,
          fedToday: false,
        ),
        PetAction.wobble,
      );
    });
  });
}
