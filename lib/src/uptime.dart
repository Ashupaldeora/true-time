import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

import 'true_time_exception.dart';

// ---------------------------------------------------------------------------
// Android (Linux) — clock_gettime(CLOCK_BOOTTIME)
// Includes time spent in deep sleep. Immune to user clock changes.
// ---------------------------------------------------------------------------

const _clockBoottime = 7;

final class _Timespec extends Struct {
  @Int64()
  external int tvSec;

  @Int64()
  external int tvNsec;
}

typedef _ClockGettimeNative = Int32 Function(
  Int32 clockId,
  Pointer<_Timespec> tp,
);
typedef _ClockGettimeDart = int Function(int clockId, Pointer<_Timespec> tp);

int _androidUptimeMs() {
  final clockGettime = DynamicLibrary.process()
      .lookupFunction<_ClockGettimeNative, _ClockGettimeDart>('clock_gettime');

  final tp = calloc<_Timespec>();
  try {
    clockGettime(_clockBoottime, tp);
    return tp.ref.tvSec * 1000 + tp.ref.tvNsec ~/ 1000000;
  } finally {
    calloc.free(tp);
  }
}

// ---------------------------------------------------------------------------
// iOS (Darwin) — mach_continuous_time()
// Includes time spent in deep sleep. Immune to user clock changes.
// ---------------------------------------------------------------------------

final class _MachTimebaseInfo extends Struct {
  @Uint32()
  external int numer;

  @Uint32()
  external int denom;
}

typedef _MachContinuousTimeNative = Uint64 Function();
typedef _MachContinuousTimeDart = int Function();

typedef _MachTimebaseInfoNative = Int32 Function(
  Pointer<_MachTimebaseInfo> info,
);
typedef _MachTimebaseInfoDart = int Function(Pointer<_MachTimebaseInfo> info);

int _iosUptimeMs() {
  final dylib = DynamicLibrary.process();

  final machContinuousTime = dylib
      .lookupFunction<_MachContinuousTimeNative, _MachContinuousTimeDart>(
    'mach_continuous_time',
  );
  final machTimebaseInfo = dylib
      .lookupFunction<_MachTimebaseInfoNative, _MachTimebaseInfoDart>(
    'mach_timebase_info',
  );

  final info = calloc<_MachTimebaseInfo>();
  try {
    machTimebaseInfo(info);
    final ticks = machContinuousTime();
    final nanos = ticks * info.ref.numer ~/ info.ref.denom;
    return nanos ~/ 1000000;
  } finally {
    calloc.free(info);
  }
}

// ---------------------------------------------------------------------------
// Public API
// ---------------------------------------------------------------------------

/// Returns device uptime in milliseconds since boot, including deep sleep.
///
/// Uses `clock_gettime(CLOCK_BOOTTIME)` on Android and
/// `mach_continuous_time()` on iOS. Both are synchronous kernel syscalls.
int getUptimeMs() {
  if (Platform.isAndroid) return _androidUptimeMs();
  if (Platform.isIOS) return _iosUptimeMs();
  throw const TrueTimeException('TrueTime supports Android and iOS only.');
}
