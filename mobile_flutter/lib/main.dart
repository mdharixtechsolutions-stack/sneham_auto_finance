import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'screens/crm_shell_screen.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';
import 'services/offline_queue_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SnehamAutoApp());
}

class SnehamAutoApp extends StatelessWidget {
  const SnehamAutoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SNEHAM AUTO FINANCE',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7FB),
      ),
      home: const _AppRoot(),
    );
  }
}

class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  Map<String, dynamic>? _session;
  bool _starting = true;
  AppUpdateInfo? _updateGate;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final restored = await ApiService.restoreSession();
      if (mounted && restored != null && restored['user'] != null) {
        setState(() => _session = restored);
      }
    } catch (_) {}

    if (mounted) setState(() => _starting = false);

    try {
      final info = await OfflineQueueService.checkForAppUpdate();
      if (mounted && info.forceUpdate) {
        setState(() => _updateGate = info);
      }
    } catch (_) {}
  }

  Future<void> _handleLogin(Map<String, dynamic> nextSession) async {
    await ApiService.saveSession(
      token: nextSession['token']?.toString(),
      refreshToken: nextSession['refreshToken']?.toString(),
    );
    if (mounted) setState(() => _session = nextSession);
  }

  Future<void> _handleLogout() async {
    await ApiService.clearSession();
    if (mounted) setState(() => _session = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_starting) {
      return const Scaffold(
        backgroundColor: Color(0xFFF4F7FB),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Color(0xFF2563EB)),
              SizedBox(height: 12),
              Text(
                'Starting SNEHAM AUTO FINANCE…',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_updateGate != null) {
      final gate = _updateGate!;
      return Scaffold(
        backgroundColor: const Color(0xFFF4F7FB),
        body: SafeArea(
          child: Center(
            child: Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFFCD34D)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'UPDATE REQUIRED',
                    style: TextStyle(
                      color: Color(0xFFB45309),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Install SNEHAM AUTO FINANCE v${gate.latestVersion}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your device is running v${gate.installedVersion}. Minimum supported version is v${gate.minSupportedVersion}.',
                    style: const TextStyle(
                      color: Color(0xFF475569),
                      fontSize: 13,
                    ),
                  ),
                  if (gate.notes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(gate.notes,
                          style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (gate.downloadUrl.isNotEmpty)
                    ElevatedButton(
                      onPressed: () {
                        final resolved =
                            Uri.parse(ApiService.baseUrl).resolve(gate.downloadUrl);
                        launchUrl(resolved,
                            mode: LaunchMode.externalApplication);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Download Latest APK'),
                    )
                  else
                    const Text(
                      'The latest APK download is not configured yet. Contact your administrator.',
                      style: TextStyle(color: Color(0xFF475569), fontSize: 13),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_session != null) {
      final user = Map<String, dynamic>.from(
        (_session!['user'] as Map?) ?? {},
      );
      return CrmShellScreen(user: user, onLogout: _handleLogout);
    }

    return LoginScreen(onLogin: _handleLogin);
  }
}
