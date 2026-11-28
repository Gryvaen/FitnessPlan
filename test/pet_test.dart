import 'dart:math' as math;

import 'package:diet/domain/pet.dart';
import 'package:flutter_test/flutter_test.dart';

const _all = {...PetClip.values};

void main() {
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

  test('clip file names are snake case', () {
    expect(PetClip.idleGo.fileName, 'idle_go');
    expect(PetClip.idleBack.fileName, 'idle_back');
    expect(PetClip.act3.fileName, 'act3');
  });

  group('entry clip', () {
    PetClip? entry({
      Set<PetClip> available = _all,
      PetMood mood = PetMood.normal,
      double todayKcal = 300,
      bool fedToday = false,
      PetClip? last,
      int seed = 1,
    }) => petEntryClip(
      random: math.Random(seed),
      available: available,
      mood: mood,
      todayKcal: todayKcal,
      fedToday: fedToday,
      last: last,
    );

    test('the first visit of a day with kcal banked is a meal', () {
      expect(entry(), PetClip.eat);
      expect(entry(mood: PetMood.low), PetClip.eat);
    });

    test('no second meal the same day, and nothing to eat yet', () {
      expect(entry(fedToday: true), isNot(PetClip.eat));
      expect(entry(todayKcal: 0, mood: PetMood.happy), isNot(PetClip.eat));
    });

    test('a low or sleepy mood plays its own clip', () {
      expect(entry(fedToday: true, mood: PetMood.low), PetClip.low);
      expect(entry(fedToday: true, mood: PetMood.sleepy), PetClip.sleepy);
    });

    test('otherwise a random own action, never the previous one', () {
      for (var seed = 0; seed < 40; seed++) {
        final c = entry(fedToday: true, last: PetClip.act2, seed: seed);
        expect(PetClip.acts, contains(c));
        expect(c, isNot(PetClip.act2));
      }
    });

    test('only picks clips the level has', () {
      final idleOnly = {PetClip.idleGo, PetClip.idleBack};
      expect(entry(available: idleOnly), isNull);
      expect(entry(available: idleOnly, mood: PetMood.low), isNull);
    });
  });

  group('next idle clip', () {
    PetClip? next({
      Set<PetClip> available = _all,
      PetClip? current,
      bool actDue = false,
      PetClip? lastAct,
      int seed = 1,
    }) => petNextIdle(
      random: math.Random(seed),
      available: available,
      current: current,
      actDue: actDue,
      lastAct: lastAct,
    );

    test('from P1 the only way is back', () {
      for (var seed = 0; seed < 20; seed++) {
        expect(
          next(current: PetClip.idleGo, actDue: true, seed: seed),
          PetClip.idleBack,
        );
      }
    });

    test('at P0 it loops or walks to P1', () {
      final seen = <PetClip?>{};
      for (var seed = 0; seed < 40; seed++) {
        seen.add(next(current: PetClip.idle, seed: seed));
      }
      expect(seen, {PetClip.idle, PetClip.idleGo});
    });

    test('an act is due: plays an own action, not the previous one', () {
      for (var seed = 0; seed < 40; seed++) {
        final c = next(
          current: PetClip.idle,
          actDue: true,
          lastAct: PetClip.act1,
          seed: seed,
        );
        expect(PetClip.acts, contains(c));
        expect(c, isNot(PetClip.act1));
      }
    });

    test('levels with only the two-pose idle walk back and forth', () {
      const twoPose = {PetClip.idleGo, PetClip.idleBack};
      expect(next(available: twoPose, actDue: true), PetClip.idleGo);
      expect(
        next(available: twoPose, current: PetClip.idleGo),
        PetClip.idleBack,
      );
      expect(
        next(available: twoPose, current: PetClip.idleBack),
        PetClip.idleGo,
      );
    });

    test('nothing to play without clips', () {
      expect(next(available: const {}), isNull);
    });
  });
}
