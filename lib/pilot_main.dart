import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'core/storage/storage_adapters.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/pilot/pilot_session.dart';
import 'features/projects/providers/projects_provider.dart';
import 'main.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SYNTHETIC_PILOT_BUILD')) {
    throw StateError('Use the isolated evaluation build script for pilot mode');
  }
  runApp(const _PilotLoader());
}

class _PilotLoader extends StatefulWidget {
  const _PilotLoader();
  @override
  State<_PilotLoader> createState() => _PilotLoaderState();
}

class _PilotLoaderState extends State<_PilotLoader> {
  late Future<PilotSession> _session;
  bool _accepted = false;
  @override
  void initState() {
    super.initState();
    _session = _open();
  }

  Future<PilotSession> _open() async => PilotSession.open(
      await getApplicationDocumentsDirectory(), const PlatformSecretStore());
  @override
  Widget build(BuildContext context) => FutureBuilder<PilotSession>(
      future: _session,
      builder: (context, snapshot) {
        final session = snapshot.data;
        if (session != null && _accepted) {
          return ProviderScope(overrides: [
            authProvider.overrideWith(
                (ref) => AuthNotifier(storage: session.credentials)),
            projectsRepositoryProvider.overrideWithValue(session.repository),
          ], child: const MedResearchApp(syntheticPilot: true));
        }
        return MaterialApp(
            home: Scaffold(
                body: SafeArea(
                    child: Padding(
          padding: const EdgeInsets.all(24),
          child: snapshot.hasError
              ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Text(
                      'The synthetic pilot could not open its storage safely. Your existing app storage has not been reset.'),
                  ElevatedButton(
                      onPressed: () => setState(() {
                            _session = _open();
                          }),
                      child: const Text('Retry')),
                ])
              : session == null
                  ? const Center(child: CircularProgressIndicator())
                  : PilotWelcome(
                      onContinue: () => setState(() {
                            _accepted = true;
                          })),
        ))));
      });
}

class PilotWelcome extends StatelessWidget {
  const PilotWelcome({super.key, required this.onContinue});
  final VoidCallback onContinue;
  @override
  Widget build(BuildContext context) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.science_outlined, size: 64),
            const SizedBox(height: 20),
            Text('Synthetic research pilot',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            const Text(
                'Use invented data only. Do not enter names, patient records, clinical images or confidential research. This evaluation build is not approved for clinical use.'),
            const SizedBox(height: 16),
            const Text(
                'Three invented entries are included. Initial demo PIN: 2468. If you change it, keep your new PIN for the next session.'),
            const SizedBox(height: 24),
            ElevatedButton(
                onPressed: onContinue,
                child: const Text('Continue with synthetic data')),
          ]);
}
