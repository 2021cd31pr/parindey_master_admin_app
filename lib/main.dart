import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/admin_provider.dart';
import 'screens/admin_login_screen.dart';
import 'screens/admin_screen.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().initialize();
  runApp(const ParindeyAdminApp());
}

class ParindeyAdminApp extends StatefulWidget {
  const ParindeyAdminApp({super.key});

  @override
  State<ParindeyAdminApp> createState() => _ParindeyAdminAppState();
}

class _ParindeyAdminAppState extends State<ParindeyAdminApp> {
  bool _isAuthenticated = ApiService.adminAccessToken != null;

  void _onAuthenticated() {
    setState(() => _isAuthenticated = true);
  }

  Future<void> _logout() async {
    await ApiService().logoutAdmin().catchError((_) {});
    if (mounted) setState(() => _isAuthenticated = false);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => AdminProvider())],
      child: MaterialApp(
        title: 'Parindey Master Admin',
        theme: AppTheme.mutedSaasTheme,
        home: _isAuthenticated
            ? AdminScreen(onLogout: _logout)
            : AdminLoginScreen(onAuthenticated: _onAuthenticated),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
