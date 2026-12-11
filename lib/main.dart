import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/admin_provider.dart';
import 'screens/admin_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().initialize();
  runApp(const ParindeyAdminApp());
}

class ParindeyAdminApp extends StatelessWidget {
  const ParindeyAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AdminProvider()),
      ],
      child: MaterialApp(
        title: 'Parindey Master Admin',
        theme: AppTheme.mutedSaasTheme,
        home: const AdminScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
