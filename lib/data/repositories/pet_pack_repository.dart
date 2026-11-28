import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../domain/pet.dart';
import '../pet/pet_clips.dart';
import 'app_update_repository.dart' show kGiteeRepo, kGithubOwner, kGithubRepo;

/// 读取某一级的动画片段：安装包里的直接读，其余从本地下载目录读。
abstract class PetClipSource {
  Map<PetClip, PetClipInfo> get clips;

  Future<Uint8List> load(PetClip clip);
}

class _BundledClipSource implements PetClipSource {
  _BundledClipSource(this.stage, this.level, this.clips);

  final PetStage stage;
  final int level;
  @override
  final Map<PetClip, PetClipInfo> clips;

  @override
  Future<Uint8List> load(PetClip clip) async {
    final data = await rootBundle.load(petClipAsset(stage, level, clip));
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }
}

class _FileClipSource implements PetClipSource {
  _FileClipSource(this.dir, this.stage, this.level, this.clips);

  final Directory dir;
  final PetStage stage;
  final int level;
  @override
  final Map<PetClip, PetClipInfo> clips;

  @override
  Future<Uint8List> load(PetClip clip) =>
      File('${dir.path}/${petPackFileName(stage, level, clip)}').readAsBytes();
}

/// 动画包：安装包不带任何动画片段（只有静态图），各级片段要用户同意后，按
/// 「时期」整套从 Gitee / GitHub Releases 下载（见宠物主页的询问弹窗），
/// 校验 sha256 后存进应用支持目录。只保留当前时期和下一个时期。
class PetPackRepository {
  PetPackRepository({
    this.client,
    Future<Directory> Function()? rootDir,
    List<Uri Function(String file)>? sources,
  }) : _rootDir = rootDir ?? _defaultRoot,
       _sources = sources ?? defaultSources;

  static Future<Directory> _defaultRoot() async =>
      Directory('${(await getApplicationSupportDirectory()).path}/pet');

  /// 先 Gitee（国内快）后 GitHub，与检查更新的顺序一致。
  static final List<Uri Function(String file)> defaultSources = [
    (f) => Uri.https(
      'gitee.com',
      '/$kGiteeRepo/releases/download/$kPetPackTag/$f',
    ),
    (f) => Uri.https(
      'github.com',
      '/$kGithubOwner/$kGithubRepo/releases/download/$kPetPackTag/$f',
    ),
  ];

  static const timeout = Duration(seconds: 40);

  /// 测试注入；为 null 时每次下载新建一个。
  final http.Client? client;
  final Future<Directory> Function() _rootDir;
  final List<Uri Function(String file)> _sources;

  /// 正在下载的时期（避免重复下载）。
  final _inFlight = <PetStage, Future<bool>>{};

  Future<Directory> _levelDir(PetStage stage, int level) async => Directory(
    '${(await _rootDir()).path}/$kPetPackTag/${stage.folder}_$level',
  );

  Future<File> _file(PetStage stage, int level, PetClip clip) async => File(
    '${(await _levelDir(stage, level)).path}/'
    '${petPackFileName(stage, level, clip)}',
  );

  Future<bool> _present(PetPackFile f) async {
    final file = await _file(f.stage, f.level, f.clip);
    return await file.exists() && await file.length() == f.info.bytes;
  }

  /// 这一级能播放的片段来源；还没下载、或这一级没有动画时为 null。
  Future<PetClipSource?> source(PetStage stage, int level) async {
    final clips = petClipsFor(stage, level);
    if (clips.isEmpty) return null;
    if (petClipsBundled(stage, level)) {
      return _BundledClipSource(stage, level, clips);
    }
    for (final clip in clips.keys) {
      if (!await _present(PetPackFile(stage, level, clip, clips[clip]!))) {
        return null;
      }
    }
    return _FileClipSource(await _levelDir(stage, level), stage, level, clips);
  }

  /// 这个时期还差多少字节没下载（0 = 已经齐了，或者根本没有动画包）。
  Future<int> missingBytes(PetStage stage) async {
    final files = petPackFiles(stage);
    final present = await Future.wait(files.map(_present));
    var total = 0;
    for (var i = 0; i < files.length; i++) {
      if (!present[i]) total += files[i].info.bytes;
    }
    return total;
  }

  /// 下载这个时期的整套动画包。[onProgress] 报告（已下载, 总共）字节，
  /// 已在本地的文件直接算作已下载。成功返回 true；任何失败都返回 false 且
  /// 不抛异常，已下好的文件保留，下次接着下。
  Future<bool> ensureStage(
    PetStage stage, {
    void Function(int done, int total)? onProgress,
  }) {
    // 回调用块体：`remove` 返回的就是这个 future，写成箭头函数会让
    // whenComplete 等它自己，永远完成不了。
    return _inFlight[stage] ??= _download(stage, onProgress).whenComplete(() {
      _inFlight.remove(stage);
    });
  }

  Future<bool> _download(
    PetStage stage,
    void Function(int done, int total)? onProgress,
  ) async {
    final files = petPackFiles(stage);
    final total = files.fold<int>(0, (s, f) => s + f.info.bytes);
    var done = 0;
    final client = this.client ?? http.Client();
    try {
      for (final f in files) {
        if (!await _present(f)) {
          final file = await _file(f.stage, f.level, f.clip);
          await file.parent.create(recursive: true);
          final bytes = await _fetch(
            client,
            file.uri.pathSegments.last,
            f.info,
          );
          if (bytes == null) return false;
          final tmp = File('${file.path}.part');
          await tmp.writeAsBytes(bytes, flush: true);
          await tmp.rename(file.path);
        }
        done += f.info.bytes;
        onProgress?.call(done, total);
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      if (this.client == null) client.close();
    }
  }

  Future<Uint8List?> _fetch(
    http.Client client,
    String name,
    PetClipInfo info,
  ) async {
    for (final source in _sources) {
      try {
        final res = await client.get(source(name)).timeout(timeout);
        if (res.statusCode != 200) continue;
        final bytes = res.bodyBytes;
        if (bytes.length != info.bytes) continue;
        if (sha256.convert(bytes).toString() != info.sha256) continue;
        return bytes;
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  /// 只留下 [keep] 里这些时期的动画包，其余（包括旧标签下的）删掉。
  Future<void> prune(Set<PetStage> keep) async {
    final root = await _rootDir();
    if (!await root.exists()) return;
    await for (final tag in root.list()) {
      if (tag is! Directory) continue;
      if (!tag.path.endsWith('/$kPetPackTag')) {
        await tag.delete(recursive: true);
        continue;
      }
      await for (final level in tag.list()) {
        final name = level.uri.pathSegments.where((s) => s.isNotEmpty).last;
        final stage = name.split('_').first;
        if (level is Directory && !keep.any((s) => s.folder == stage)) {
          await level.delete(recursive: true);
        }
      }
    }
  }

  /// 删除全部已下载的动画包（「我的」页里关掉动画时）。
  Future<void> deleteAll() async {
    final root = await _rootDir();
    if (await root.exists()) await root.delete(recursive: true);
  }
}
