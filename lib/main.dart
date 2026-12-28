import 'package:flutter/material.dart';

import 'models/user.dart';
import 'screens/home_page.dart';
import 'screens/login_page.dart';
import 'services/auth_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StepUpApp());
}

class StepUpApp extends StatelessWidget {
  const StepUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StepUp',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF16A36A),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F9F7),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E8E3)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E8E3)),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final AuthService _auth = AuthService();
  late Future<AppUser?> _sessionFuture;
  AppUser? _user;

  @override
  void initState() {
    super.initState();
    _sessionFuture = _auth.restoreSession();
  }

  void _onAuthenticated(AppUser user) {
    setState(() => _user = user);
  }

  Future<void> _onLogout() async {
    try {
      await _auth.logout();
    } catch (_) {
      // The local token is cleared in AuthService even if the API is unreachable.
    } finally {
      if (mounted) {
        setState(() {
          _user = null;
          // Prevent FutureBuilder from restoring the completed pre-logout session.
          _sessionFuture = Future.value(null);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_user != null) {
      return HomePage(user: _user!, onLogout: _onLogout, api: _auth.api);
    }

    return FutureBuilder<AppUser?>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 42),
                    const SizedBox(height: 12),
                    const Text(
                      'Tidak dapat memeriksa sesi ke server.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => setState(() {
                        _sessionFuture = _auth.restoreSession();
                      }),
                      child: const Text('Coba lagi'),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _sessionFuture = Future.value(null);
                      }),
                      child: const Text('Lanjut ke login'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final restoredUser = snapshot.data;
        if (restoredUser != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _user == null) setState(() => _user = restoredUser);
          });
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        return LoginPage(auth: _auth, onAuthenticated: _onAuthenticated);
      },
    );
  }
}
