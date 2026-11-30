import 'dart:io';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import 'package:diet/domain/goal_quotes.dart';
import 'package:diet/domain/models.dart';

void main() {
  final han = RegExp(r'[\u4e00-\u9fff]');

  test('app quotes match the bilingual sources and use the stated meters', () {
    for (final (goal, chinese, english) in [
      ('Cut', kCutQuotes, kCutQuotesEn),
      ('Maintain', kMaintainQuotes, kMaintainQuotesEn),
      ('Bulk', kBulkQuotes, kBulkQuotesEn),
    ]) {
      final rows = File('design/Quotation/${goal}_Quotation.md')
          .readAsLinesSync()
          .where((line) => RegExp(r'^\| \d+ \|').hasMatch(line))
          .map((line) => line.split('|').map((cell) => cell.trim()).toList())
          .toList();
      expect(rows, hasLength(30));
      expect(rows.map((row) => row[3]), orderedEquals(chinese));
      expect(rows.map((row) => row[4]), orderedEquals(english));
      expect(chinese.toSet(), hasLength(30));

      for (final (index, row) in rows.indexed) {
        // 字数 column is "N 言" (every verse has N characters) or "a/b 言"
        // (verses alternate a, b, a, b…, e.g. parallel prose).
        final meterMatch = RegExp(r'^(\d+(?:/\d+)*) 言$').firstMatch(row[2]);
        expect(meterMatch, isNotNull, reason: 'row ${index + 1}: ${row[2]}');
        final meters = meterMatch!.group(1)!.split('/').map(int.parse).toList();
        expect(row[3], isNot(contains(',')), reason: 'use full-width ，');
        final verses = row[3]
            .split(RegExp(r'[，。？！；]'))
            .where((verse) => verse.isNotEmpty)
            .toList();
        expect(verses, isNotEmpty);
        for (final (i, verse) in verses.indexed) {
          expect(
            han.allMatches(verse),
            hasLength(meters[i % meters.length]),
            reason: verse,
          );
        }
        expect(row[5], isNotEmpty);
      }
    }
  });

  test('every English quote is non-empty and contains no Han characters', () {
    for (final list in [kCutQuotesEn, kMaintainQuotesEn, kBulkQuotesEn]) {
      for (final quote in list) {
        expect(quote, isNotEmpty);
        expect(han.hasMatch(quote), isFalse, reason: 'Han chars in: $quote');
      }
    }
  });

  test('goalQuoteForDay picks Chinese for zh and English for en', () {
    const zh = Locale('zh');
    const en = Locale('en');
    final day = DateTime(2026, 3, 1);

    for (final goal in FitnessGoal.values) {
      final zhQuote = goalQuoteForDay(goal, day, zh);
      final enQuote = goalQuoteForDay(goal, day, en);
      expect(han.hasMatch(zhQuote), isTrue, reason: 'expected Han for $goal');
      expect(
        han.hasMatch(enQuote),
        isFalse,
        reason: 'expected no Han for $goal',
      );
    }
  });

  test('goalQuoteForDay is deterministic per day', () {
    const en = Locale('en');
    final day = DateTime(2026, 3, 1);
    final again = goalQuoteForDay(FitnessGoal.cut, day, en);
    final same = goalQuoteForDay(FitnessGoal.cut, day, en);
    expect(again, same);
  });

  test('zh and en quotes for the same day share the same list index', () {
    const zh = Locale('zh');
    const en = Locale('en');
    for (final day in [
      DateTime(2026, 1, 1),
      DateTime(2026, 3, 1),
      DateTime(2026, 12, 31),
    ]) {
      for (final goal in FitnessGoal.values) {
        final zhList = switch (goal) {
          FitnessGoal.cut => kCutQuotes,
          FitnessGoal.maintain => kMaintainQuotes,
          FitnessGoal.bulk => kBulkQuotes,
        };
        final enList = switch (goal) {
          FitnessGoal.cut => kCutQuotesEn,
          FitnessGoal.maintain => kMaintainQuotesEn,
          FitnessGoal.bulk => kBulkQuotesEn,
        };
        final zhQuote = goalQuoteForDay(goal, day, zh);
        final enQuote = goalQuoteForDay(goal, day, en);
        expect(enList[zhList.indexOf(zhQuote)], enQuote);
      }
    }
  });
}
