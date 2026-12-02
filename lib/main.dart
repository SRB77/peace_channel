import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/services/firebase_service.dart';
import 'package:peace_channel/core/theme/app_theme.dart';
import 'package:peace_channel/features/auth/views/auth_gate.dart';
import 'package:peace_channel/shared/widgets/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService.initialize();
  runApp(const PeaceChannelApp());
}

/// Root widget for the Peace Channel Flutter application.
class PeaceChannelApp extends StatelessWidget {
  const PeaceChannelApp({super.key, this.homeTab, this.isCoordinator = true});

  final Widget? homeTab;
  final bool isCoordinator;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Peace Channel',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: homeTab != null
          ? AppShell(
              homeTab: homeTab,
              isCoordinator: isCoordinator,
            )
          : const AuthGate(),
    );
  }
}
