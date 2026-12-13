import 'package:material_ui/material_ui.dart';
import '../models/subscription_plan.dart';
import '../providers/app_state.dart';

class PaywallScreen extends StatelessWidget {
  final AppState appState;

  const PaywallScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Unlock Premium'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              const SizedBox(height: 24),
              const Icon(Icons.stars_rounded, size: 72, color: Colors.amber),
              const SizedBox(height: 16),
              Text('Unlock Unlimited\nVoice Translation',
                  style: theme.textTheme.headlineMedium,
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('Translate speech in real-time without limits',
                  style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
              const SizedBox(height: 32),
              _benefitRow(Icons.timer_off, 'No daily time limit', theme),
              _benefitRow(Icons.translate, 'All 6 languages', theme),
              _benefitRow(Icons.offline_bolt, '100% offline', theme),
              _benefitRow(Icons.speed, 'Faster processing', theme),
              const SizedBox(height: 32),
              ...SubscriptionPlan.values.map((plan) =>
                  _planCard(plan, plan == SubscriptionPlan.yearly, theme, context)),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    appState.activatePro();
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  icon: const Icon(Icons.flash_on),
                  label: const Text('Activate Demo Pro'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.amber,
                    side: const BorderSide(color: Colors.amber),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text('Demo Pro gives full access for testing purposes',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.center),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _benefitRow(IconData icon, String label, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 16),
          Text(label, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }

  Widget _planCard(SubscriptionPlan plan, bool isBestValue, ThemeData theme, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Card(
        color: isBestValue
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.2)
            : null,
        child: InkWell(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${plan.title} selected - ${plan.priceFormatted}')),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isBestValue)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          margin: const EdgeInsets.only(bottom: 4),
                          decoration: BoxDecoration(
                            color: Colors.amber,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text('BEST VALUE',
                              style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.black, fontWeight: FontWeight.bold)),
                        ),
                      Text(plan.title, style: theme.textTheme.titleLarge),
                      if (plan.subtitle.isNotEmpty)
                        Text(plan.subtitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(plan.priceFormatted, style: theme.textTheme.headlineMedium),
                    Text('per ${plan.days == 7 ? 'week' : plan.days == 30 ? 'month' : 'year'}',
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}