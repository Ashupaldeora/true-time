import 'dart:convert';

import 'package:http/http.dart' as http;

import 'true_time_exception.dart';
import 'uptime.dart';

/// Provides accurate UTC time that is immune to device clock changes.
///
/// Syncs once with a server at startup, then uses the device's monotonic
/// uptime clock (via FFI syscall) to calculate elapsed time.
///
/// The uptime clock:
/// - Cannot be changed by the user
/// - Keeps ticking during deep sleep and background
/// - Only resets on device reboot (which restarts the app anyway)
///
/// ```dart
/// await TrueTime.initialize(serverTimeUrl: 'https://your-server.com/time');
///
/// // Synchronous — use anywhere, even in build() or Stream.periodic
/// final now = TrueTime.now();
/// ```
class TrueTime {
  TrueTime._();

  static DateTime? _serverTimeAtSync;
  static int? _uptimeAtSync;

  /// Whether TrueTime has been successfully synced with the server.
  static bool get isSynced =>
      _serverTimeAtSync != null && _uptimeAtSync != null;

  /// Sync with a server endpoint. Call once at app startup.
  ///
  /// [serverTimeUrl] — URL that returns the current server time.
  ///
  /// [parser] — Custom function to extract a [DateTime] from the response
  /// body. Defaults to parsing `{"utc_time": "2026-05-15T12:00:00Z"}`.
  ///
  /// [httpHeaders] — Optional headers sent with the request.
  ///
  /// Throws [TrueTimeException] if the server request fails.
  static Future<void> initialize({
    required String serverTimeUrl,
    DateTime Function(String responseBody)? parser,
    Map<String, String>? httpHeaders,
  }) async {
    final uptimeBefore = getUptimeMs();

    final response = await http.get(
      Uri.parse(serverTimeUrl),
      headers: httpHeaders,
    );

    if (response.statusCode != 200) {
      throw TrueTimeException(
        'Server returned status ${response.statusCode}',
      );
    }

    final uptimeAfter = getUptimeMs();

    final serverTime = parser != null
        ? parser(response.body)
        : _defaultParser(response.body);

    // Use midpoint to compensate for network round-trip
    final roundTripMs = uptimeAfter - uptimeBefore;
    _uptimeAtSync = uptimeBefore + (roundTripMs ~/ 2);
    _serverTimeAtSync = serverTime;
  }

  /// Returns the current accurate UTC time. **Synchronous.**
  ///
  /// Safe to use in `build()`, `Stream.periodic`, timers, or anywhere.
  ///
  /// Falls back to the device's current UTC time if TrueTime is not synced
  /// (e.g., if [initialize] hasn't been called or failed).
  static DateTime now() {
    if (!isSynced) {
      return DateTime.now().toUtc();
    }

    final currentUptime = getUptimeMs();
    final elapsedMs = currentUptime - _uptimeAtSync!;
    return _serverTimeAtSync!.add(Duration(milliseconds: elapsedMs));
  }

  static DateTime _defaultParser(String responseBody) {
    final json = jsonDecode(responseBody) as Map<String, dynamic>;
    final utcTime = json['utc_time'] as String;
    return DateTime.parse(utcTime).toUtc();
  }
}
