import 'package:diet/ui/pet/goal_scroll_layout.dart';
import 'package:diet/ui/pet/scroll_clip_player.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final goal in GoalScrollLayout.unrollAnimated) {
    testWidgets(
      'the $goal unroll clip plays from its first to its last frame',
      (tester) async {
        await tester.runAsync(() async {
          final player = ScrollClipPlayer(
            'assets/goals/picker_unroll_$goal.webp',
          );
          expect(player.ready, isFalse);
          await player.load();
          expect(player.ready, isTrue);
          // ~30fps over GoalScrollLayout.unrollMs.
          expect(player.frameCount, closeTo(GoalScrollLayout.unrollMs / 33, 2));
          final first = player.frameAt(0);
          expect(first.a, isNotNull);
          expect(first.t, 0);

          // Play it through; between frames it blends two neighbours.
          var blended = false;
          for (var p = 0.0; p <= 1.0; p += 0.01) {
            player.seek(p);
            await Future<void>.delayed(const Duration(milliseconds: 10));
            final f = player.frameAt(p);
            expect(f.a, isNotNull, reason: 'p=$p');
            if (f.b != null && f.t > 0) blended = true;
          }
          expect(blended, isTrue);
          player.seek(1);
          await Future<void>.delayed(const Duration(milliseconds: 50));
          final last = player.frameAt(1);
          expect(last.a, isNotNull);
          expect(last.b, isNull);

          player.dispose();
          expect(player.frameAt(1).a, isNull);
        });
      },
    );
  }

  testWidgets('a fresh player starts from the first frame again', (
    tester,
  ) async {
    await tester.runAsync(() async {
      const asset = 'assets/goals/picker_unroll_cut.webp';
      final once = ScrollClipPlayer(asset);
      await once.load();
      for (var p = 0.0; p <= 1.0; p += 0.05) {
        once.seek(p);
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      once.dispose();

      final again = ScrollClipPlayer(asset);
      await again.load();
      expect(again.frameAt(0).a, isNotNull);
      again.dispose();
    });
  });
}
