import 'package:flutter/material.dart';
import 'isar_service.dart';

/// Never turn a failed migration/key read into an empty database or PIN setup.
class StorageGate extends StatefulWidget {
  const StorageGate({super.key, required this.child, this.initialize});
  final Widget child;
  final Future<void> Function()? initialize;
  @override
  State<StorageGate> createState() => _StorageGateState();
}

class _StorageGateState extends State<StorageGate> {
  late Future<void> _ready;
  @override
  void initState() {
    super.initState();
    _ready = _initialize();
  }

  Future<void> _initialize() =>
      Future<void>.sync(widget.initialize ?? IsarService.initialize);
  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
      future: _ready,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError) {
          return widget.child;
        }
        return MaterialApp(
            home: Scaffold(
                body: Center(
                    child: Padding(
          padding: const EdgeInsets.all(24),
          child: snapshot.hasError
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text(
                      'Storage could not be opened safely. Your stored data has not been reset. Unlock the device and retry. Do not reinstall or clear app data.'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                      onPressed: () => setState(() {
                            _ready = _initialize();
                          }),
                      child: const Text('Retry')),
                ])
              : const CircularProgressIndicator(),
        ))));
      });
}
