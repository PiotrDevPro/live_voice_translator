import 'package:material_ui/material_ui.dart';
import '../providers/app_state.dart';
import '../widgets/level_indicator.dart';
import '../widgets/recording_button.dart';
import '../widgets/transcription_panel.dart';
import '../widgets/translation_panel.dart';
import 'paywall_screen.dart';

/// Main home screen: recording + transcription + translation
class HomeScreen extends StatefulWidget {
  final AppState appState;

  const HomeScreen({super.key, required this.appState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: state,
      builder: (ctx, _) {
        // Check if paywall needed
        if (state.shouldShowPaywall) {
          // Delay show to avoid build-phase navigation issues
          final navigator = Navigator.of(context);
          Future(() {
            if (mounted) {
              navigator.push(
                MaterialPageRoute(
                  builder: (_) => PaywallScreen(appState: state),
                ),
              );
            }
          });
        }

        // Resolve language display
        // targetLang resolved inline below if needed

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(
              'Live Voice Translator',
              style: theme.textTheme.titleLarge,
            ),
            centerTitle: true,
            actions: [
              // Free / Pro badge
              Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: state.isPro
                      ? Colors.amber.withValues(alpha: 0.2)
                      : theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: state.isPro
                        ? Colors.amber
                        : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Text(
                  state.isPro ? 'Pro' : 'Free',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: state.isPro ? Colors.amber : theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              const SizedBox(height: 8),

              // Progress/Timer info
              if (!state.isPro) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: 16,
                        color: state.remainingFreeSeconds < 120
                            ? Colors.orange
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        state.remainingFreeSeconds > 0
                            ? 'Free: ${_formatDuration(state.remainingFreeSeconds)} remaining'
                            : 'Free limit reached',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: state.remainingFreeSeconds < 120
                              ? Colors.orange
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
              ],

              // Level indicator
              if (state.isRecording)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: LevelIndicator(amplitude: state.currentAmplitude),
                ),

              // Transcription panel (original text)
              Expanded(
                flex: 3,
                child: TranscriptionPanel(
                  text: state.currentTranscription,
                  detectedLanguage: state.currentDetectedLanguage,
                  isInterim: state.isInterim,
                  selectedLanguage: state.sourceLanguage,
                  onLanguageChanged: (code) => state.setSourceLanguage(code),
                ),
              ),

              // Swap languages button
              Center(
                child: IconButton(
                  icon: const Icon(Icons.swap_vert),
                  tooltip: 'Swap languages',
                  onPressed: () => state.swapLanguages(),
                  style: IconButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(8),
                  ),
                ),
              ),

              // Translation panel
              Expanded(
                flex: 4,
                child: TranslationPanel(
                  text: state.currentTranslation,
                  isTranslating: state.isTranslating,
                  isProcessing: state.isProcessing,
                  isTtsEnabled: state.isTtsEnabled,
                  onTtsToggle: () => state.toggleTts(),
                  selectedLanguage: state.targetLanguage,
                  onLanguageChanged: (code) => state.setTargetLanguage(code),
                ),
              ),

              // Recording button
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: RecordingButton(
                  isRecording: state.isRecording,
                  isPaused: state.isPaused,
                  isProcessing: state.isProcessing,
                  onStart: () => state.startRecording(),
                  onPause: () => state.pauseRecording(),
                  onStop: () => state.stopRecording(),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  String _formatDuration(int seconds) {
    if (seconds < 0) return '∞';
    final min = seconds ~/ 60;
    final sec = seconds % 60;
    return '${min}m ${sec}s';
  }
}
