import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

enum NetworkFailureKind {
  offline,
  connection,
  dns,
  timeout,
  secureConnection,
  http,
  invalidResponse,
  integrity,
  storage,
  storageFull,
  missingDownload,
  noReleases,
  unknown,
}

/// Transport facts only; user-facing text is supplied by the localization layer.
class NetworkFailure implements Exception {
  const NetworkFailure(
    this.kind, {
    this.source,
    this.statusCode,
    this.causes = const [],
  });

  final NetworkFailureKind kind;
  final String? source;
  final int? statusCode;
  final List<NetworkFailure> causes;

  factory NetworkFailure.from(Object error, {String? source}) {
    if (error is NetworkFailure) {
      return NetworkFailure(
        error.kind,
        source: source ?? error.source,
        statusCode: error.statusCode,
        causes: error.causes,
      );
    }
    final NetworkFailureKind kind;
    if (error is TimeoutException) {
      kind = NetworkFailureKind.timeout;
    } else if (error is HandshakeException || error is TlsException) {
      kind = NetworkFailureKind.secureConnection;
    } else if (error is SocketException) {
      final text = error.message.toLowerCase();
      kind =
          text.contains('network is unreachable') ||
              text.contains('network is down')
          ? NetworkFailureKind.offline
          : text.contains('host lookup') ||
                text.contains('name or service') ||
                text.contains('nodename')
          ? NetworkFailureKind.dns
          : NetworkFailureKind.connection;
    } else if (error is http.ClientException) {
      kind = NetworkFailureKind.connection;
    } else if (error is FileSystemException) {
      kind = error.osError?.errorCode == 28
          ? NetworkFailureKind.storageFull
          : NetworkFailureKind.storage;
    } else if (error is FormatException || error is TypeError) {
      kind = NetworkFailureKind.invalidResponse;
    } else {
      kind = NetworkFailureKind.unknown;
    }
    return NetworkFailure(kind, source: source);
  }

  factory NetworkFailure.aggregate(List<NetworkFailure> failures) {
    return NetworkFailure(
      failures.isNotEmpty &&
              failures.every((f) => f.kind == NetworkFailureKind.offline)
          ? NetworkFailureKind.offline
          : NetworkFailureKind.unknown,
      causes: List.unmodifiable(failures),
    );
  }

  /// Android DownloadManager reason codes. Unknown native errors stay unknown.
  factory NetworkFailure.download(int? reason, {String? source}) =>
      NetworkFailure(
        switch (reason ?? 0) {
          >= 400 && <= 599 => NetworkFailureKind.http,
          1006 => NetworkFailureKind.storageFull,
          1001 || 1007 || 1009 => NetworkFailureKind.storage,
          1004 || 1005 => NetworkFailureKind.connection,
          _ => NetworkFailureKind.unknown,
        },
        source: source,
        statusCode: reason != null && reason >= 400 && reason <= 599
            ? reason
            : null,
      );

  @override
  String toString() => 'NetworkFailure(${kind.name})';
}

typedef NetworkStatusQuery = Future<bool?> Function();

/// false means positively offline; null means unsupported or unavailable.
Future<bool?> queryNetworkStatus() async {
  try {
    return await const MethodChannel(
      'fitness_plan/network',
    ).invokeMethod<bool>('isConnected').timeout(const Duration(seconds: 2));
  } catch (_) {
    return null;
  }
}

Future<void> requireNetwork(NetworkStatusQuery query) async {
  bool? connected;
  try {
    connected = await query();
  } catch (_) {
    return;
  }
  if (connected == false) {
    throw const NetworkFailure(NetworkFailureKind.offline);
  }
}
