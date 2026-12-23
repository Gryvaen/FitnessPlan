import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../domain/pet.dart';
import '../network/network_failure.dart';
import '../pet/pet_clips.dart';
import 'app_update_repository.dart' show kGiteeRepo, kGithubOwner, kGithubRepo;

/// 读取某一级的动画片段：安装包里的直接读，其余从本地下载目录读。
abstract class PetClipSource {
  Map<PetClip, PetClipInfo> get clips;

  Future<Uint8List> load(PetClip clip);

  /// 片段声音的位置：本地文件的绝对路径，或者包内素材（`assets/` 开头）；
  /// 这一段没有声音时为 null。
  String? audioPath(PetClip clip);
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

  // 安装包不带声音（动画都在下载包里）。
  @override
  String? audioPath(PetClip clip) => null;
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

  @override
  String? audioPath(PetClip clip) => clips[clip]?.audio == null
      ? null
      : '${dir.path}/${petPackAudioFileName(stage, level, clip)}';
}

/// debug / profile 版 APK 里直接带着的全部动画包（见
/// android/app/build.gradle.kts 的 copyPetPacksDev）。
const kPetDevPackDir = 'assets/pet_packs';

class _DevPackSource implements PetClipSource {
  _DevPackSource(this.bundle, this.stage, this.level, this.clips);

  final AssetBundle bundle;
  final PetStage stage;
  final int level;
  @override
  final Map<PetClip, PetClipInfo> clips;

  @override
  Future<Uint8List> load(PetClip clip) async {
    final data = await bundle.load(
      '$kPetDevPackDir/${petPackFileName(stage, level, clip)}',
    );
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  @override
  String? audioPath(PetClip clip) => clips[clip]?.audio == null
      ? null
      : '$kPetDevPackDir/${petPackAudioFileName(stage, level, clip)}';
}

/// 动画包：安装包不带任何动画片段（只有静态图），各级片段要用户同意后，按
/// 「时期」整套从 Gitee / GitHub Releases 下载（见宠物主页的询问弹窗），
/// 校验 sha256 后存进应用支持目录。只保留当前时期和下一个时期。
class PetPackRepository {
  PetPackRepository({
    this.client,
    this.networkStatus = queryNetworkStatus,
    Future<Directory> Function()? rootDir,
    List<Uri Function(String file)>? sources,
    AssetBundle? devBundle,
  }) : _rootDir = rootDir ?? _defaultRoot,
       _sources = sources ?? defaultSources,
       _devBundle = devBundle ?? (kReleaseMode ? null : rootBundle);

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
  final NetworkStatusQuery networkStatus;
  final Future<Directory> Function() _rootDir;
  final List<Uri Function(String file)> _sources;

  final AssetBundle? _devBundle;
  Future<bool>? _devBundled;

  /// debug / profile 版是否带着动画包（看最小的一个文件在不在）。带着就
  /// 直接从包里读，不下载、也不问。
  Future<bool> _hasDevPacks() => _devBundled ??= () async {
    final bundle = _devBundle;
    final files = petPackFiles(PetStage.baby);
    if (bundle == null || files.isEmpty) return false;
    final probe = files.reduce((a, b) => a.bytes <= b.bytes ? a : b);
    try {
      final data = await bundle.load('$kPetDevPackDir/${probe.fileName}');
      return data.lengthInBytes == probe.bytes;
    } catch (_) {
      return false;
    }
  }();

  /// 正在下载的时期（避免重复下载）。
  final _inFlight = <PetStage, Future<bool>>{};

  Future<Directory> _levelDir(PetStage stage, int level) async => Directory(
    '${(await _rootDir()).path}/$kPetPackTag/${stage.folder}_$level',
  );

  Future<File> _file(PetPackFile f) async =>
      File('${(await _levelDir(f.stage, f.level)).path}/${f.fileName}');

  Future<bool> _present(PetPackFile f) async {
    final file = await _file(f);
    return await file.exists() && await file.length() == f.bytes;
  }

  /// 这一级能播放的片段来源；还没下载、或这一级没有动画时为 null。
  Future<PetClipSource?> source(PetStage stage, int level) async {
    final clips = petClipsFor(stage, level);
    if (clips.isEmpty) return null;
    if (petClipsBundled(stage, level)) {
      return _BundledClipSource(stage, level, clips);
    }
    if (await _hasDevPacks()) {
      return _DevPackSource(_devBundle!, stage, level, clips);
    }
    for (final f in petPackFiles(stage).where((f) => f.level == level)) {
      if (!await _present(f)) return null;
    }
    return _FileClipSource(await _levelDir(stage, level), stage, level, clips);
  }

  /// 这个时期还差多少字节没下载（0 = 已经齐了，或者根本没有动画包）。
  Future<int> missingBytes(PetStage stage) async {
    if (await _hasDevPacks()) return 0;
    final files = petPackFiles(stage);
    final present = await Future.wait(files.map(_present));
    var total = 0;
    for (var i = 0; i < files.length; i++) {
      if (!present[i]) total += files[i].bytes;
    }
    return total;
  }

  /// 下载这个时期的整套动画包。[onProgress] 报告（已下载, 总共）字节，
  /// 已在本地的文件直接算作已下载。成功返回 true；任何失败都返回 false 且
  /// 不抛异常，已下好的文件保留，下次接着下。
  Future<bool> ensureStage(
    PetStage stage, {
    void Function(int done, int total)? onProgress,
    void Function(NetworkFailure failure)? onFailure,
  }) {
    // 回调用块体：`remove` 返回的就是这个 future，写成箭头函数会让
    // whenComplete 等它自己，永远完成不了。
    return _inFlight[stage] ??= _download(stage, onProgress, onFailure)
        .whenComplete(() {
          _inFlight.remove(stage);
        });
  }

  Future<bool> _download(
    PetStage stage,
    void Function(int done, int total)? onProgress,
    void Function(NetworkFailure failure)? onFailure,
  ) async {
    if (await _hasDevPacks()) return true;
    final files = petPackFiles(stage);
    final total = files.fold<int>(0, (s, f) => s + f.bytes);
    var done = 0;
    final client = this.client ?? http.Client();
    try {
      var checkedNetwork = false;
      for (final f in files) {
        if (!await _present(f)) {
          if (!checkedNetwork) {
            await requireNetwork(networkStatus);
            checkedNetwork = true;
          }
          final file = await _file(f);
          await file.parent.create(recursive: true);
          final bytes = await _fetch(client, f);
          final tmp = File('${file.path}.part');
          await tmp.writeAsBytes(bytes, flush: true);
          await tmp.rename(file.path);
        }
        done += f.bytes;
        onProgress?.call(done, total);
      }
      return true;
    } catch (error) {
      onFailure?.call(NetworkFailure.from(error));
      return false;
    } finally {
      if (this.client == null) client.close();
    }
  }

  Future<Uint8List> _fetch(http.Client client, PetPackFile f) async {
    final failures = <NetworkFailure>[];
    for (final source in _sources) {
      final uri = source(f.fileName);
      try {
        final res = await client.get(uri).timeout(timeout);
        if (res.statusCode != 200) {
          throw NetworkFailure(
            NetworkFailureKind.http,
            statusCode: res.statusCode,
          );
        }
        final bytes = res.bodyBytes;
        if (bytes.length != f.bytes ||
            sha256.convert(bytes).toString() != f.sha256) {
          throw const NetworkFailure(NetworkFailureKind.integrity);
        }
        return bytes;
      } catch (error) {
        failures.add(NetworkFailure.from(error, source: uri.host));
      }
    }
    if (failures.isEmpty) {
      throw const NetworkFailure(NetworkFailureKind.unknown);
    }
    throw NetworkFailure.aggregate(failures);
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
