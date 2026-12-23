import '../data/network/network_failure.dart';
import 'app_localizations.dart';

extension NetworkFailureL10n on NetworkFailure {
  String describe(AppLocalizations l10n) {
    if (kind == NetworkFailureKind.offline) return l10n.networkOffline;
    if (causes.isNotEmpty) {
      // A source may fail on several manifests; show each distinct reason once.
      return causes
          .map(
            (f) =>
                '${f.source == null ? '' : '${f.source}：'}${f.describe(l10n)}',
          )
          .toSet()
          .join('\n');
    }
    return switch (kind) {
      NetworkFailureKind.offline => l10n.networkOffline,
      NetworkFailureKind.connection => l10n.networkConnection,
      NetworkFailureKind.dns => l10n.networkDns,
      NetworkFailureKind.timeout => l10n.networkTimeout,
      NetworkFailureKind.secureConnection => l10n.networkSecureConnection,
      NetworkFailureKind.http => switch (statusCode) {
        403 => l10n.networkForbidden,
        404 => l10n.networkNotFound,
        429 => l10n.networkRateLimited,
        _ => l10n.networkHttp('${statusCode ?? ''}'),
      },
      NetworkFailureKind.invalidResponse => l10n.networkInvalidResponse,
      NetworkFailureKind.integrity => l10n.networkIntegrity,
      NetworkFailureKind.storage => l10n.networkStorage,
      NetworkFailureKind.storageFull => l10n.networkStorageFull,
      NetworkFailureKind.missingDownload => l10n.networkMissingDownload,
      NetworkFailureKind.noReleases => l10n.networkNoReleases,
      NetworkFailureKind.unknown => l10n.networkUnknown,
    };
  }
}
