import 'package:material_ui/material_ui.dart';
import '../core/languages.dart';

/// Panel showing the original transcribed text and its detected language
class TranscriptionPanel extends StatelessWidget {
  final String text;
  final String detectedLanguage; // BCP-47 code
  final bool isInterim; // true = live (in-progress) transcription, not final
  final String selectedLanguage; // source language code
  final ValueChanged<String>? onLanguageChanged;

  const TranscriptionPanel({
    super.key,
    required this.text,
    required this.detectedLanguage,
    this.isInterim = false,
    this.selectedLanguage = 'auto',
    this.onLanguageChanged,
  });

  void _showLanguagePicker(BuildContext context) {
    final languages = AppLanguages.allWithAuto;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'I speak…',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Select the language you are speaking',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 300,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: languages.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final lang = languages[i];
                    final isSelected = lang.code == selectedLanguage;

                    return ListTile(
                      leading: Icon(
                        lang.isAuto
                            ? Icons.phonelink_setup
                            : Icons.language,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                      title: Text(
                        '${lang.nativeName}${lang.isAuto ? ' (${AppLanguages.deviceLanguageCode.toUpperCase()})' : ''}',
                      ),
                      subtitle: lang.isAuto
                          ? Text('Auto-detect speech language')
                          : Text(lang.name),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                      selected: isSelected,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        onLanguageChanged?.call(lang.code);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasText = text.isNotEmpty;

    // Determine display label for the selected source lang
    final displayLang = selectedLanguage == 'auto'
        ? AppLanguages.autoDevice
        : AppLanguages.findByCode(selectedLanguage);
    final displayLabel = displayLang?.nativeName ?? selectedLanguage.toUpperCase();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tappable language selector chip
            GestureDetector(
              onTap: () => _showLanguagePicker(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.arrow_drop_down,
                      size: 16,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      displayLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.unfold_more,
                      size: 14,
                      color: theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.7),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Scrollable text area to prevent BOTTOM OVERFLOW
            Expanded(
              child: SingleChildScrollView(
                reverse: true,
                child: Text(
                  hasText ? text : 'Speak now...',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: hasText
                        ? (isInterim
                            ? theme
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7)
                            : theme.colorScheme.onSurface)
                        : theme.colorScheme.onSurfaceVariant,
                    fontWeight: hasText ? FontWeight.w500 : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}