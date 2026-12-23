import 'dart:async';
import 'dart:io';
import 'package:diet/data/network/network_failure.dart';
import 'package:diet/l10n/app_localizations_en.dart';
import 'package:diet/l10n/app_localizations_zh.dart';
import 'package:diet/l10n/network_failure_l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('classifies transport errors without labelling DNS as offline', () {
    final cases = <Object, NetworkFailureKind>{
      TimeoutException('secret URL'): NetworkFailureKind.timeout,
      const SocketException('Network is unreachable'):
          NetworkFailureKind.offline,
      const SocketException('Failed host lookup'): NetworkFailureKind.dns,
      const SocketException('Connection refused'):
          NetworkFailureKind.connection,
      const HandshakeException('certificate'):
          NetworkFailureKind.secureConnection,
      http.ClientException('private URL'): NetworkFailureKind.connection,
      const FormatException('bad json'): NetworkFailureKind.invalidResponse,
      const FileSystemException('disk', '/private', OSError('full', 28)):
          NetworkFailureKind.storageFull,
      Exception('raw secret'): NetworkFailureKind.unknown,
    };
    for (final entry in cases.entries) {
      final failure = NetworkFailure.from(entry.key);
      expect(failure.kind, entry.value);
      expect(failure.describe(AppLocalizationsZh()), isNot(contains('secret')));
      expect(failure.describe(AppLocalizationsEn()), isNot(contains('secret')));
    }
  });
  test('formats distinct source failures and HTTP status codes', () {
    final failure = NetworkFailure.aggregate([
      const NetworkFailure(NetworkFailureKind.timeout, source: 'GitHub'),
      const NetworkFailure(
        NetworkFailureKind.http,
        source: 'Gitee',
        statusCode: 429,
      ),
    ]);
    expect(
      failure.describe(AppLocalizationsZh()),
      allOf(
        contains('GitHub'),
        contains('超时'),
        contains('Gitee'),
        contains('429'),
      ),
    );
    for (final status in [403, 404, 429, 500, 503]) {
      expect(
        NetworkFailure(
          NetworkFailureKind.http,
          statusCode: status,
        ).describe(AppLocalizationsEn()),
        contains('$status'),
      );
    }
  });
  test('maps native download HTTP, disk and missing task errors', () {
    expect(NetworkFailure.download(503).statusCode, 503);
    expect(NetworkFailure.download(1006).kind, NetworkFailureKind.storageFull);
    expect(NetworkFailure.download(1007).kind, NetworkFailureKind.storage);
    expect(NetworkFailure.download(1000).kind, NetworkFailureKind.unknown);
  });
  test(
    'network bridge distinguishes offline, online and unavailable',
    () async {
      const channel = MethodChannel('fitness_plan/network');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      for (final connected in [false, true, null]) {
        messenger.setMockMethodCallHandler(channel, (_) async => connected);
        expect(await queryNetworkStatus(), connected);
      }
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: 'unavailable'),
      );
      expect(await queryNetworkStatus(), isNull);
      await expectLater(
        requireNetwork(() async => false),
        throwsA(
          isA<NetworkFailure>().having(
            (e) => e.kind,
            'kind',
            NetworkFailureKind.offline,
          ),
        ),
      );
      await requireNetwork(() async => null);
    },
  );
}
