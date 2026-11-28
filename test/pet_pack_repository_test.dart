import 'dart:io';
import 'dart:typed_data';

import 'package:diet/data/pet/pet_clips.dart';
import 'package:diet/data/repositories/pet_pack_repository.dart';
import 'package:diet/domain/pet.dart';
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
  Uint8List bytesFor(PetClipInfo info) => Uint8List(info.bytes);

  File localFile(PetPackFile f) => File(
    '${root.path}/$kPetPackTag/${f.stage.folder}_${f.level}/'
    '${petPackFileName(f.stage, f.level, f.clip)}',
  );

  void writeLocal(Iterable<PetPackFile> which) {
    for (final f in which) {
      localFile(f)
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytesFor(f.info));
    }
  }

  test('the pup stage pack is every clip of every level', () {
    expect(files, isNotEmpty);
    expect(files.any((f) => f.level == 1), isTrue);
    expect(petPackBytes(stage), files.fold<int>(0, (s, f) => s + f.info.bytes));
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
          (f) =>
              petPackFileName(f.stage, f.level, f.clip) ==
              req.url.pathSegments.last,
        );
        return http.Response.bytes(bytesFor(f.info), 200);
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
  });

  test('missing bytes count only what is not on disk yet', () async {
    final firstLevel = files.where((f) => f.level == files.first.level);
    writeLocal(firstLevel);
    final repo = PetPackRepository(rootDir: () async => root);
    expect(
      await repo.missingBytes(stage),
      petPackBytes(stage) - firstLevel.fold<int>(0, (s, f) => s + f.info.bytes),
    );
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
