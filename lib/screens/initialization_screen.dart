import 'package:material_ui/material_ui.dart';
import '../providers/app_state.dart';
import '../services/model_download_service.dart';
import '../services/translation_service.dart';
import 'home_screen.dart';

/// First-launch screen: download models with progress bar
class InitializationScreen extends StatefulWidget {
  final AppState appState;

  const InitializationScreen({super.key, required this.appState});

  @override
  State<InitializationScreen> createState() => _InitializationScreenState();
}

class _InitializationScreenState extends State<InitializationScreen> {
  final ModelDownloadService _downloadService = ModelDownloadService.getInstance();
  final TranslationService _translationService = TranslationService.getInstance();

  bool _isDownloading = false;
  double _progress = 0;
  String _statusMessage = 'Checking models...';
  // ignore: unused_field
  bool _modelsReady = false;
  bool _hasError = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkModels());
  }

  Future<void> _checkModels() async {
    setState(() {
      _isDownloading = false;
      _statusMessage = 'Checking Whisper model...';
      _hasError = false;
    });

    try {
      // Clean up any old model files (e.g. ggml-base.bin)
      await _downloadService.cleanupOldModel();

      // Check Whisper model
      final whisperExists = await _downloadService.isModelDownloaded();
      if (!whisperExists) {
        await _downloadWhisperModel();
      }

      setState(() {
        _statusMessage = 'Checking translation models...';
        _progress = 0.9;
      });

      // Check & download ML Kit language models
      final targetLang = widget.appState.targetLanguage;
      final langToDownload = targetLang == 'auto'
          ? 'en'
          : targetLang;
      await _translationService.downloadLanguageModel(langToDownload);

      setState(() {
        _progress = 1.0;
        _statusMessage = 'All models ready!';
        _modelsReady = true;
      });

      // Delay briefly so user sees 100%
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        await widget.appState.completeFirstLaunch();
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => HomeScreen(appState: widget.appState),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
        _statusMessage = 'Error downloading models';
        _isDownloading = false;
      });
    }
  }

  Future<void> _downloadWhisperModel() async {
    setState(() {
      _isDownloading = true;
      _statusMessage = 'Downloading Whisper model (75 MB)...';
      _progress = 0;
    });

    await _downloadService.downloadModel(
      onProgress: (progress) {
        if (mounted) {
          setState(() {
            _progress = progress * 0.85; // max 85% for whisper
          });
        }
      },
      onComplete: () {
        if (mounted) {
          setState(() {
            _progress = 0.85;
            _isDownloading = false;
            _statusMessage = 'Whisper model ready!';
          });
        }
      },
    );
  }

  Future<void> _retry() async {
    setState(() {
      _hasError = false;
      _errorMessage = '';
      _progress = 0;
      _statusMessage = 'Retrying...';
    });
    await _checkModels();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // App icon
              Icon(
                Icons.translate,
                size: 80,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Live Voice Translator',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Setting up offline models...',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 48),

              // Progress
              if (_isDownloading || _progress > 0) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _progress > 0 && _progress < 1 ? _progress : null,
                    minHeight: 8,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color?>(theme.colorScheme.primary),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              Text(
                _statusMessage,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),

              if (_hasError) ...[
                const SizedBox(height: 24),
                Icon(
                  Icons.error_outline,
                  size: 48,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  _errorMessage,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}