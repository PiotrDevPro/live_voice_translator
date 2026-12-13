import 'package:material_ui/material_ui.dart';
import '../core/languages.dart';

/// Panel showing the translated text in large font
class TranslationPanel extends StatelessWidget {
  final String text;
  final bool isTranslating;
  final bool isProcessing;
  final bool isTtsEnabled;
  final VoidCallback? onTtsToggle;
  final String selectedLanguage; // target language code
  final ValueChanged<String>? onLanguageChanged;

  const TranslationPanel({
    super.key,
    required this.text,
    this.isTranslating = false,
    this.isProcessing = false,
    this.isTtsEnabled = true,
    this.onTtsToggle,
    this.selectedLanguage = 'en',
    this.onLanguageChanged,
  });

  void _showLanguagePicker(BuildContext context) {
    final languages = AppLanguages.allReal; // target can only be a real language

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
                'Translate to…',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Select the target translation language',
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
                        Icons.language,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                      title: Text(lang.nativeName),
                      subtitle: Text(lang.name),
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

    // Determine display label for the target language
    final displayLang = AppLanguages.findByCode(selectedLanguage);
    final displayLabel = displayLang?.nativeName ?? selectedLanguage.toUpperCase();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.translate,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                // Language selector chip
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
                        Text(
                          displayLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.unfold_more,
                          size: 14,
                          color: theme.colorScheme.primary.withValues(alpha: 0.7),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isTranslating || isProcessing) ...[
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
                const Spacer(),
                // TTS toggle button
                IconButton(
                  icon: Icon(
                    isTtsEnabled ? Icons.volume_up : Icons.volume_off,
                    color: isTtsEnabled
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  tooltip: isTtsEnabled ? 'Mute speech' : 'Enable speech',
                  onPressed: onTtsToggle,
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Scrollable text area to prevent BOTTOM OVERFLOW
            Expanded(
              child: SingleChildScrollView(
                reverse: true,
                child: Text(
                  hasText
                      ? text
                      : (isTranslating ? 'Translating...' : 'Translation will appear here'),
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontSize: hasText ? 36 : 20,
                    color: hasText
                        ? theme.colorScheme.onSurface
                        : (isTranslating
                            ? theme
                                .colorScheme
                                .onSurfaceVariant
                                .withValues(alpha: 0.6)
                            : theme.colorScheme.onSurfaceVariant),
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