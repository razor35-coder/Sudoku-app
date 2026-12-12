import 'package:flutter/material.dart';

import '../../app/scope.dart';
import '../../app/theme.dart';
import '../../l10n/strings.dart';
import '../../services/premium.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final premium = AppScope.read(context).premium;
      if (premium.storeState != PremiumStoreState.ready) premium.connect();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final premium = app.premium;
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = context.boardColors;

    Widget benefit(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );

    final product = premium.product;
    return Scaffold(
      appBar: AppBar(title: Text(s.premium)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Icon(
                Icons.workspace_premium_outlined,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                s.premiumTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                s.premiumSub,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(color: colors.note),
              ),
              const SizedBox(height: 24),
              benefit(Icons.lightbulb_outline_rounded, s.premiumBenefitHints),
              benefit(Icons.favorite_outline_rounded, s.premiumBenefitSupport),
              benefit(Icons.auto_awesome_outlined, s.premiumBenefitFuture),
              const SizedBox(height: 28),
              if (premium.isPremium)
                Text(
                  s.premiumOwned,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                )
              else if (premium.storeState == PremiumStoreState.loading)
                const Center(child: CircularProgressIndicator())
              else if (premium.storeState == PremiumStoreState.unavailable ||
                  product == null)
                Text(s.storeUnavailable, textAlign: TextAlign.center)
              else
                FilledButton(
                  onPressed: () async {
                    final started = await premium.buy();
                    if (!started && context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(s.purchaseFailed)));
                    }
                  },
                  child: Text(s.buyFor(product.price)),
                ),
              if (premium.lastError != null && !premium.isPremium) ...[
                const SizedBox(height: 8),
                Text(
                  s.purchaseFailed,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.wrong),
                ),
              ],
              const SizedBox(height: 12),
              if (!premium.isPremium)
                TextButton(
                  onPressed: premium.storeState == PremiumStoreState.unavailable
                      ? null
                      : () async {
                          await premium.restore();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(s.restoreDone)),
                            );
                          }
                        },
                  child: Text(s.restore),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
