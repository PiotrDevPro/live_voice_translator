import 'package:material_ui/material_ui.dart';
import 'app.dart';
import 'providers/app_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final appState = AppState();
  await appState.initialize();

  runApp(VoiceTranslatorApp(appState: appState));
}
