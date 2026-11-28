import 'package:diet/domain/spirit_pet.dart';
import 'package:diet/ui/profile/pet/pet_pose.dart';
import 'package:diet/ui/profile/pet/pet_skeleton.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sk = petSkeletonOf(PetStage.child)!;
  PetSkeletonFrame rest(double _) =>
      const PetSkeletonFrame(offset: Offset.zero, rotation: 0, bones: {});

  test('the rest pose leaves every vertex where it was drawn', () {
    final world = petSolveSkeleton(sk, rest(0));
    for (final layer in sk.skins.keys) {
      final mesh = petMeshOf(PetStage.child, layer)!;
      final skinned = mesh.skin(world);
      for (var i = 0; i < skinned.length; i++) {
        expect(skinned[i], closeTo(mesh.rest[i], 1e-3), reason: layer);
      }
    }
  });

  test('weights are normalised and only use the layer\'s bones', () {
    for (final MapEntry(key: layer, value: skin) in sk.skins.entries) {
      final mesh = petMeshOf(PetStage.child, layer)!;
      final allowed = {for (final b in skin.bones) sk.indexOf(b)};
      for (var v = 0; v < mesh.vertexCount; v++) {
        var sum = 0.0;
        for (var k = 0; k < 3; k++) {
          final w = mesh.weights[3 * v + k];
          sum += w;
          if (w > 0) expect(allowed, contains(mesh.bones[3 * v + k]));
        }
        expect(sum, closeTo(1, 1e-4), reason: '$layer #$v');
      }
    }
  });

  test('squashing the spine keeps the feet planted and lowers the head', () {
    final frame = petDriveSkeleton(
      (t) => const PetPose(scaleY: 0.86, scaleX: 1.09),
      0,
      canvasHeight: 375,
      idleLook: false,
    );
    final world = petSolveSkeleton(sk, frame);
    final root = sk.bones[sk.indexOf('root')];
    final head = sk.bones[sk.indexOf('head')];
    expect(
      (world[sk.indexOf('root')].apply(root.from) - root.from).distance,
      lessThan(1e-6),
    );
    expect(
      world[sk.indexOf('head')].apply(head.from).dy,
      greaterThan(head.from.dy + 5),
    );
  });

  test('a jump excites the ears and tail, and they settle again', () {
    final jiggle = PetJiggle(sk);
    PetSkeletonFrame jump(double t) => petDriveSkeleton(
      (time) => PetPose(dy: time > 0 && time < 0.6 ? -0.1 : 0),
      t,
      canvasHeight: 375,
      idleLook: false,
    );
    var peak = 0.0;
    for (var i = 1; i < 60; i++) {
      jiggle.step(i / 60, 1 / 60, jump);
      peak = [
        peak,
        ...jiggle.offsets.values.map((v) => v.abs()),
      ].reduce((a, b) => a > b ? a : b);
    }
    expect(peak, greaterThan(0.02));
    for (var i = 60; i < 600; i++) {
      jiggle.step(i / 60, 1 / 60, jump);
    }
    for (final v in jiggle.offsets.values) {
      expect(v.abs(), lessThan(1e-3));
    }
  });
}
