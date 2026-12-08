import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/ui_utils.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../services/api_client.dart';
import '../widgets/common.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  late Future<List<Plan>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<ApiClient>().plans();
  }

  String _price(int v) {
    final s = v.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
      b.write(s[i]);
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final userPlan = context.watch<AuthProvider>().user?.plan ?? 'free';

    return Scaffold(
      appBar: AppBar(title: Text(s.t('premium'))),
      body: FutureBuilder<List<Plan>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ErrorRetry(
              message: context.errorText(snap.error!),
              retryLabel: s.t('retry'),
              onRetry: () => setState(() => _future = context.read<ApiClient>().plans()),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              for (final p in snap.data!) ...[
                _PlanCard(
                  plan: p,
                  title: s.t('plan_${p.code}'),
                  isCurrent: p.code == userPlan,
                  priceText: p.priceUzs == 0 ? s.t('plan_free') : '${_price(p.priceUzs)} ${s.t('per_month')}',
                  limitText: '${p.dailyLimit} ${s.t('per_day')}',
                  featureNames: p.features.map((f) => s.t('f_$f')).toList(),
                  currentLabel: s.t('current_plan'),
                ),
                const SizedBox(height: 16),
              ],
              // To'lov hali ulanmagan — tugma faol emas va buni ochiq aytadi.
              FilledButton.icon(
                onPressed: null,
                icon: const Icon(Icons.lock_clock_outlined),
                label: Text(s.t('payment_soon'), textAlign: TextAlign.center),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.title,
    required this.isCurrent,
    required this.priceText,
    required this.limitText,
    required this.featureNames,
    required this.currentLabel,
  });

  final Plan plan;
  final String title;
  final bool isCurrent;
  final String priceText;
  final String limitText;
  final List<String> featureNames;
  final String currentLabel;

  @override
  Widget build(BuildContext context) {
    final premium = plan.code == 'premium';
    final fg = premium ? Colors.white : null;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: premium ? AppColors.gradient : null,
        color: premium ? null : Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: isCurrent ? Border.all(color: AppColors.purple, width: 2) : null,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (premium) const Icon(Icons.workspace_premium, color: Colors.white),
          if (premium) const SizedBox(width: 8),
          Text(title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: fg)),
          const Spacer(),
          if (isCurrent)
            Chip(label: Text(currentLabel), visualDensity: VisualDensity.compact),
        ]),
        const SizedBox(height: 6),
        Text(priceText, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: fg)),
        Text(limitText, style: TextStyle(color: premium ? Colors.white70 : Theme.of(context).hintColor)),
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final f in featureNames)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: premium ? Colors.white24 : AppColors.purple.withAlpha(30),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(f, style: TextStyle(fontSize: 12, color: fg)),
            ),
        ]),
      ]),
    );
  }
}
