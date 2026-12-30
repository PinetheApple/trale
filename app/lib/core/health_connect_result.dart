/// Why a Health Connect import ended the way it did.
///
/// Every failure mode used to surface as `0`, which left "Imported 0
/// measurements." meaning anything from "Health Connect holds no weight
/// records" to "the read threw".
enum HealthConnectImportStatus {
  /// The read went through. The count may still be zero.
  success,

  /// Another import or export was still running, so this run did nothing.
  busy,

  /// Health Connect is not installed or not supported on this device.
  unavailable,

  /// Read permission for weight is missing.
  missingPermission,

  /// The read failed. The exception is in the log.
  failed,
}

/// Outcome of importing weight measurements from Health Connect.
class HealthConnectImportResult {
  /// Constructor.
  const HealthConnectImportResult(
    this.status, {
    this.count = 0,
    this.historyLimited = false,
  });

  /// Why the import ended the way it did.
  final HealthConnectImportStatus status;

  /// Number of measurements added to the local database.
  final int count;

  /// Whether Health Connect withheld everything older than 30 days.
  ///
  /// Health Connect only discloses the 30 days before the read permission was
  /// granted unless the app also holds `READ_HEALTH_DATA_HISTORY`, so a full
  /// history import without it silently comes back capped.
  final bool historyLimited;
}

/// Outcome of a bidirectional Health Connect sync.
class HealthConnectSyncResult {
  /// Constructor.
  const HealthConnectSyncResult({
    required this.importResult,
    required this.exported,
  });

  /// Outcome of the import half of the sync.
  final HealthConnectImportResult importResult;

  /// Number of measurements written to Health Connect.
  final int exported;
}
