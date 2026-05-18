import 'package:flutter/material.dart';
import 'package:true_time/true_time.dart';

void main() => runApp(const TrueTimeDemo());

class TrueTimeDemo extends StatefulWidget {
  const TrueTimeDemo({super.key});

  @override
  State<TrueTimeDemo> createState() => _TrueTimeDemoState();
}

class _TrueTimeDemoState extends State<TrueTimeDemo> {
  String _status = 'Not synced';
  String _trueTime = '--';
  String _deviceTime = '--';

  Future<void> _syncAndShowTime() async {
    setState(() => _status = 'Syncing...');

    try {
      await TrueTime.initialize(
        serverTimeUrl: 'https://your-server.com/api/time',
      );
      setState(() => _status = 'Synced ✅');
      _refreshTime();
    } on TrueTimeException catch (e) {
      setState(() => _status = 'Error: $e');
    }
  }

  Future<void> _refreshTime() async {
    if (!TrueTime.isSynced) return;

    final now = await TrueTime.now();
    setState(() {
      _trueTime = now.toLocal().toString();
      _deviceTime = DateTime.now().toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('TrueTime Demo')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Status: $_status'),
              const SizedBox(height: 24),
              Text('TrueTime: $_trueTime'),
              const SizedBox(height: 8),
              Text('Device:   $_deviceTime'),
              const SizedBox(height: 8),
              const Text(
                'Try changing your device clock — TrueTime stays accurate.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _syncAndShowTime,
                child: const Text('Sync'),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _refreshTime,
                child: const Text('Refresh Time'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
