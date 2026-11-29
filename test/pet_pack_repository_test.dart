import 'dart:io';

import 'package:diet/data/pet/pet_clips.dart';
import 'package:diet/data/repositories/pet_pack_repository.dart';
import 'package:diet/domain/pet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('pet_pack_test'));
  tearDown(() => root.deleteSync(recursive: true));

  const stage = PetStage.baby;
  final files = petPackFiles(stage);

  // Stand-in bytes of the right length (their sha256 never matches).
  Uint8List bytesFor(PetPackFile f) => Uint8List(f.bytes);

  File localFile(PetPackFile f) => File(
    '${root.path}/$kPetPackTag/${f.stage.folder}_${f.level}/'
    '${f.fileName}',
  );

  void writeLocal(Iterable<PetPackFile> which) {
    for (final f in which) {
      localFile(f)
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytesFor(f));
    }
  }

  test('the pup stage pack is every clip of every level', () {
    expect(files, isNotEmpty);
    expect(files.any((f) => f.level == 1), isTrue);
    expect(petPackBytes(stage), files.fold<int>(0, (s, f) => s + f.bytes));
    expect(petPackBytes(PetStage.teen), 0);
  });

  test('nothing plays before download; empty stages need none', () async {
    final repo = PetPackRepository(rootDir: () async => root);
    expect(await repo.source(PetStage.baby, 1), isNull);
    expect(await repo.source(PetStage.teen, 3), isNull);
    expect(await repo.missingBytes(PetStage.teen), 0);
    expect(await repo.ensureStage(PetStage.teen), isTrue);
  });

  test('wrong bytes are rejected on every source, Gitee first', () async {
    final hits = <String>[];
    final repo = PetPackRepository(
      rootDir: () async => root,
      client: MockClient((req) async {
        hits.add(req.url.host);
        final f = files.firstWhere(
          (f) => f.fileName == req.url.pathSegments.last,
        );
        return http.Response.bytes(bytesFor(f), 200);
      }),
    );
    expect(await repo.ensureStage(stage), isFalse);
    expect(hits.take(2), ['gitee.com', 'github.com']);
    expect(await repo.missingBytes(stage), petPackBytes(stage));
  });

  test('files already on disk count as downloaded, with progress', () async {
    writeLocal(files);
    final progress = <int>[];
    final repo = PetPackRepository(
      rootDir: () async => root,
      client: MockClient((_) async => http.Response('offline', 500)),
    );
    expect(
      await repo.ensureStage(stage, onProgress: (d, _) => progress.add(d)),
      isTrue,
    );
    expect(progress.last, petPackBytes(stage));
    expect(await repo.missingBytes(stage), 0);
    final level = files.first.level;
    final source = await repo.source(stage, level);
    expect(source, isNotNull);
    expect(source!.clips.keys, petClipsFor(stage, level).keys);
    // One-shot clips carry their sound; the idle family stays silent.
    expect(source.audioPath(PetClip.poke), endsWith('_poke.m4a'));
    expect(File(source.audioPath(PetClip.poke)!).existsSync(), isTrue);
    expect(source.audioPath(PetClip.idle), isNull);
  });

  test('one-shot clips ship their Kling sound in the same pack', () {
    const oneShots = {
      PetClip.act1,
      PetClip.act2,
      PetClip.act3,
      PetClip.act4,
      PetClip.eat,
      PetClip.poke,
      PetClip.sleepy,
      PetClip.low,
    };
    for (var level = 1; level <= kPetLevelsPerStage; level++) {
      petClipsFor(stage, level).forEach((clip, info) {
        expect(
          info.audio != null,
          oneShots.contains(clip),
          reason: 'lv$level $clip',
        );
      });
    }
    final sounds = files.where((f) => f.audio).toList();
    expect(sounds, isNotEmpty);
    expect(sounds.every((f) => f.fileName.endsWith('.m4a')), isTrue);
    // Each sound sits right after its clip.
    for (final s in sounds) {
      final i = files.indexOf(s);
      expect(files[i - 1].clip, s.clip);
      expect(files[i - 1].audio, isFalse);
    }
  });

  test('a level without its sounds is not ready to play', () async {
    final level = files.first.level;
    writeLocal(files.where((f) => f.level == level && !f.audio));
    final repo = PetPackRepository(rootDir: () async => root);
    expect(await repo.source(stage, level), isNull);
  });

  test('missing bytes count only what is not on disk yet', () async {
    final firstLevel = files.where((f) => f.level == files.first.level);
    writeLocal(firstLevel);
    final repo = PetPackRepository(rootDir: () async => root);
    expect(
      await repo.missingBytes(stage),
      petPackBytes(stage) - firstLevel.fold<int>(0, (s, f) => s + f.bytes),
    );
  });

  test(
    'a debug build carrying the packs plays them without downloading',
    () async {
      final repo = PetPackRepository(
        rootDir: () async => root,
        devBundle: _DevBundle(files),
        client: MockClient((_) async => fail('nothing is downloaded')),
      );
      expect(await repo.missingBytes(stage), 0);
      expect(await repo.ensureStage(stage), isTrue);
      final level = files.first.level;
      final source = await repo.source(stage, level);
      expect(source, isNotNull);
      expect(
        (await source!.load(PetClip.poke)).length,
        petClipsFor(stage, level)[PetClip.poke]!.bytes,
      );
      expect(
        source.audioPath(PetClip.poke),
        '$kPetDevPackDir/baby_lv01_poke.m4a',
      );
      expect(source.audioPath(PetClip.idle), isNull);
    },
  );

  test('without the packs in the build it falls back to downloading', () async {
    final repo = PetPackRepository(
      rootDir: () async => root,
      devBundle: _DevBundle(const []),
    );
    expect(await repo.missingBytes(stage), petPackBytes(stage));
    expect(await repo.source(stage, 1), isNull);
  });

  test('prune keeps the given stages and drops old tags', () async {
    final repo = PetPackRepository(rootDir: () async => root);
    Directory('${root.path}/$kPetPackTag/baby_2').createSync(recursive: true);
    Directory('${root.path}/$kPetPackTag/child_3').createSync(recursive: true);
    Directory('${root.path}/pet-assets-v0/baby_2').createSync(recursive: true);
    await repo.prune({PetStage.child, PetStage.teen});
    expect(Directory('${root.path}/$kPetPackTag/baby_2').existsSync(), isFalse);
    expect(Directory('${root.path}/$kPetPackTag/child_3').existsSync(), isTrue);
    expect(Directory('${root.path}/pet-assets-v0').existsSync(), isFalse);

    await repo.deleteAll();
    expect(root.existsSync(), isFalse);
    root.createSync(); // for tearDown
  });
}

/// The packs as a debug APK carries them, under assets/pet_packs/.
class _DevBundle extends CachingAssetBundle {
  _DevBundle(List<PetPackFile> files)
    : _sizes = {
        for (final f in files) '$kPetDevPackDir/${f.fileName}': f.bytes,
      };

  final Map<String, int> _sizes;

  @override
  Future<ByteData> load(String key) async {
    final size = _sizes[key];
    if (size == null) throw StateError('missing $key');
    return ByteData(size);
  }
}
