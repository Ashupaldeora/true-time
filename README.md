# true_time

Tamper-proof time for Flutter.

Syncs with your server **once** at startup, then uses the device's **monotonic uptime clock** (via direct FFI syscall) to provide accurate UTC time — immune to device clock changes and background drift.

## The Problem

`DateTime.now()` reads the device's wall clock, which:
- Users can change manually → your countdowns break
- `Timer.periodic` drifts when the app is backgrounded

## How It Works

```
App startup:
  serverTime = fetchFromYourServer()     // one HTTP call
  uptime     = getDeviceUptime()         // FFI syscall, ~0ms, synchronous

Later (even hours later, even after backgrounding):
  accurateNow = serverTime + (currentUptime - uptimeAtSync)
```

The device uptime clock:
- **Cannot** be changed by the user
- **Keeps ticking** during deep sleep and background
- Only resets on reboot — which restarts your app anyway
- Accessed via FFI syscall — **synchronous**, no async needed

| Platform | Syscall | Includes Sleep? |
|----------|---------|-----------------|
| Android | `clock_gettime(CLOCK_BOOTTIME)` | ✅ |
| iOS | `mach_continuous_time()` | ✅ |

## Usage

### 1. Add dependency

```yaml
dependencies:
  true_time:
    git:
      url: https://github.com/your-org/true_time.git
      ref: main
```

### 2. Initialize once at app startup

```dart
import 'package:true_time/true_time.dart';

await TrueTime.initialize(
  serverTimeUrl: 'https://your-server.com/api/time',
);
```

### 3. Get accurate time anywhere (synchronous!)

```dart
final now = TrueTime.now();           // UTC DateTime, sync
final local = TrueTime.now().toLocal(); // local time
```

### 4. Countdown timer example

```dart
Stream.periodic(const Duration(seconds: 1), (_) {
  final remaining = eventEndTime.difference(TrueTime.now());
  return remaining;
});
```

## Server Response Format

By default, the package expects your server to return:

```json
{
  "utc_time": "2026-05-15T12:00:00Z"
}
```

### Custom Parser

If your server returns a different format, provide a custom parser:

```dart
await TrueTime.initialize(
  serverTimeUrl: 'https://your-server.com/time',
  parser: (responseBody) {
    final json = jsonDecode(responseBody);
    return DateTime.parse(json['timestamp']);
  },
);
```

## API

| Member | Type | Description |
|--------|------|-------------|
| `TrueTime.initialize()` | `Future<void>` | Sync with server. Call once at startup. |
| `TrueTime.now()` | `DateTime` | Current accurate UTC time. **Synchronous.** |
| `TrueTime.isSynced` | `bool` | Whether initialization succeeded. |

## How is `now()` synchronous?

Instead of using Flutter's `MethodChannel` (which is async), this package calls the OS uptime functions **directly via `dart:ffi`**. These are kernel syscalls that take nanoseconds to execute — no async, no platform channel overhead, no native Kotlin/Swift code needed.
