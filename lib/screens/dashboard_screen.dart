import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/features.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import 'chat_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenPremium});
  final VoidCallback onOpenPremium;

  void _open(BuildContext context, AppFeature f, SettingsProvider s) {
    if (!f.available) {
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(f.icon, size: 44, color: AppColors.purple),
            const SizedBox(height: 12),
            Text('${s.t('f_${f.code}')} — ${s.t('soon')}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(s.t('soon_desc'), textAlign: TextAlign.center),
          ]),
        ),
      );
      return;
    }
    final isPremium = context.read<AuthProvider>().user?.isPremium ?? false;
    if (f.premium && !isPremium) {
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.workspace_premium, size: 44, color: AppColors.purple),
            const SizedBox(height: 12),
            Text(s.t('premium_title'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(s.t('premium_desc'), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                Navigator.pop(c);
                onOpenPremium();
              },
              child: Text(s.t('see_plans')),
            ),
          ]),
        ),
      );
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChatScreen(feature: f.code)));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final name = auth.user?.fullName.split(' ').first ?? '';

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: auth.refreshUsage,
        child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            sliver: SliverToBoxAdapter(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${s.t('hello')}${name.isNotEmpty ? ', $name' : ''} 👋',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(s.t('what_today'), style: TextStyle(color: Theme.of(context).hintColor, fontSize: 15)),
                const SizedBox(height: 20),
                _UsageCard(onUpgrade: onOpenPremium),
                const SizedBox(height: 20),
              ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.25),
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final f = appFeatures[i];
                  return _FeatureCard(
                    feature: f,
                    title: s.t('f_${f.code}'),
                    subtitle: s.t('f_${f.code}_d'),
                    badge: f.available ? (f.premium ? s.t('premium_only') : null) : s.t('soon'),
                    onTap: () => _open(context, f, s),
                  );
                },
                childCount: appFeatures.length,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _UsageCard extends StatelessWidget {
  const _UsageCard({required this.onUpgrade});
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final u = auth.usage;
    final premium = auth.user?.isPremium ?? false;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(gradient: AppColors.gradient, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(s.t('requests_left'), style: const TextStyle(color: Colors.white70)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
            child: Text(premium ? s.t('plan_premium') : s.t('plan_free'),
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 6),
        Text(u == null ? '—' : '${u.remaining} / ${u.dailyLimit}',
            style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: u == null ? 0 : 1 - u.progress),
            duration: const Duration(milliseconds: 700),
            builder: (_, v, __) => LinearProgressIndicator(
                value: v, minHeight: 8, backgroundColor: Colors.white24, color: Colors.white),
          ),
        ),
        if (!premium) ...[
          const SizedBox(height: 12),
          GestureDetector(
            onTap: onUpgrade,
            child: Row(children: [
              const Icon(Icons.workspace_premium, color: Colors.white, size: 18),
              const SizedBox(width: 6),
              Text(s.t('premium'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              const Icon(Icons.chevron_right, color: Colors.white),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard(
      {required this.feature, required this.title, required this.subtitle, required this.onTap, this.badge});

  final AppFeature feature;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dim = !feature.available;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  gradient: dim ? null : AppColors.gradient,
                  color: dim ? Theme.of(context).disabledColor.withAlpha(40) : null,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(feature.icon, color: dim ? Theme.of(context).disabledColor : Colors.white, size: 22),
              ),
              const Spacer(),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                      color: AppColors.purple.withAlpha(40), borderRadius: BorderRadius.circular(8)),
                  child: Text(badge!,
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.purple)),
                ),
            ]),
            const Spacer(),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: dim ? Theme.of(context).hintColor : null)),
            const SizedBox(height: 2),
            Text(subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
          ]),
        ),
      ),
    );
  }
}
