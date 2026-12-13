import 'package:material_ui/material_ui.dart';
import 'core/theme.dart';
import 'providers/app_state.dart';
import 'screens/home_screen.dart';
import 'screens/initialization_screen.dart';

/// Root app widget
class VoiceTranslatorApp extends StatelessWidget {
  final AppState appState;

  const VoiceTranslatorApp({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Live Voice Translator',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: ListenableBuilder(
        listenable: appState,
        builder: (ctx, _) {
          if (!appState.isInitialized) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (appState.isFirstLaunch) {
            return InitializationScreen(appState: appState);
          }
          return HomeScreen(appState: appState);
        },
      ),
    );
  }
}