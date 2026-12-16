import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/async_view.dart';
import '../../../shared/format.dart';
import '../../../shared/ui/app_logo.dart';
import '../../staff/viewmodel/staff_session_viewmodel.dart';
import '../model/business_info.dart';
import '../viewmodel/owner_tools_viewmodels.dart';

/// Egy menüpont a vállalkozói „Továbbiak" oldalon. A `feature` a csomag-funkció kulcsa (null: mindig elérhető).
class OwnerMenuItem {
  const OwnerMenuItem(this.route, this.icon, this.label, {this.feature});

  final String route;
  final IconData icon;
  final String Function(AppLocalizations l10n) label;
  final String? feature;
}

class OwnerMenuGroup {
  const OwnerMenuGroup(this.title, this.items);

  final String Function(AppLocalizations l10n) title;
  final List<OwnerMenuItem> items;
}

/// A menü felépítése: új oldal felvételekor itt kell egy sort hozzáadni.
final ownerMenu = <OwnerMenuGroup>[
  OwnerMenuGroup((l) => l.menuGroupBooking, [
    OwnerMenuItem('/owner/services', Icons.content_cut_rounded, (l) => l.ownerServices),
    OwnerMenuItem('/owner/staff', Icons.badge_outlined, (l) => l.ownerStaff),
    OwnerMenuItem('/owner/addons', Icons.add_circle_outline, (l) => l.ownerAddons, feature: 'addons'),
    OwnerMenuItem('/owner/group-sessions', Icons.groups_rounded, (l) => l.ownerGroupSessions),
    OwnerMenuItem('/owner/breaks', Icons.free_breakfast_outlined, (l) => l.ownerBreaks),
    OwnerMenuItem('/owner/waitlist', Icons.hourglass_empty_rounded, (l) => l.ownerWaitlist, feature: 'waitlist'),
    OwnerMenuItem('/owner/reviews', Icons.star_outline_rounded, (l) => l.ownerReviews, feature: 'reviews'),
  ]),
  OwnerMenuGroup((l) => l.menuGroupSales, [
    OwnerMenuItem('/owner/passes', Icons.confirmation_number_outlined, (l) => l.ownerPasses, feature: 'passes'),
    OwnerMenuItem('/owner/pass-types', Icons.card_giftcard_rounded, (l) => l.ownerPassTypes, feature: 'passes'),
    OwnerMenuItem('/owner/loyalty', Icons.stars_rounded, (l) => l.ownerLoyalty, feature: 'loyalty'),
    OwnerMenuItem('/owner/campaigns', Icons.campaign_outlined, (l) => l.ownerCampaigns, feature: 'campaigns'),
  ]),
  OwnerMenuGroup((l) => l.menuGroupFinance, [
    OwnerMenuItem('/owner/register', Icons.point_of_sale_outlined, (l) => l.ownerRegister, feature: 'register'),
    OwnerMenuItem('/owner/expenses', Icons.receipt_long_outlined, (l) => l.ownerExpenses, feature: 'expenses'),
    OwnerMenuItem('/owner/payouts', Icons.account_balance_outlined, (l) => l.ownerPayouts),
    OwnerMenuItem('/owner/quotes', Icons.request_quote_outlined, (l) => l.ownerQuotes, feature: 'standalone_invoicing'),
    OwnerMenuItem('/owner/auto-documents', Icons.receipt_outlined, (l) => l.ownerAutoDocuments, feature: 'own_invoicing'),
    OwnerMenuItem(
      '/owner/missing-documents',
      Icons.report_gmailerrorred_outlined,
      (l) => l.ownerMissingDocuments,
      feature: 'own_invoicing',
    ),
  ]),
  OwnerMenuGroup((l) => l.menuGroupOperations, [
    OwnerMenuItem('/owner/products', Icons.inventory_2_outlined, (l) => l.ownerProducts, feature: 'inventory'),
    OwnerMenuItem('/owner/suppliers', Icons.local_shipping_outlined, (l) => l.ownerSuppliers, feature: 'purchasing'),
    OwnerMenuItem('/owner/purchasing', Icons.assignment_outlined, (l) => l.ownerPurchasing, feature: 'purchasing'),
    OwnerMenuItem('/owner/timesheet', Icons.schedule_rounded, (l) => l.ownerTimesheet, feature: 'timesheet'),
    OwnerMenuItem('/owner/activity', Icons.history_rounded, (l) => l.ownerActivityLog, feature: 'activity_log'),
  ]),
  OwnerMenuGroup((l) => l.menuGroupSettings, [
    OwnerMenuItem('/owner/qr', Icons.qr_code_2_rounded, (l) => l.ownerQr),
    OwnerMenuItem('/owner/settings', Icons.settings_outlined, (l) => l.ownerSettings),
    OwnerMenuItem('/owner/hours', Icons.schedule_rounded, (l) => l.ownerHours),
    OwnerMenuItem('/owner/leaves', Icons.beach_access_outlined, (l) => l.ownerLeaves),
    OwnerMenuItem('/owner/time-off', Icons.event_busy_outlined, (l) => l.ownerAddLeave),
    OwnerMenuItem('/owner/notifications', Icons.notifications_none_rounded, (l) => l.ownerNotifications),
  ]),
];

/// A vállalkozói „Továbbiak" oldal (View): a design szerinti márkaszínű menü – fejléc, a vállalkozás és a felhasználó,
/// csoportosított pontok; a csomagban nem szereplő funkciók lezárva. A csomag állapota az előfizetés oldalra visz
/// (a kezelése a webes felületen történik).
class OwnerMorePage extends ConsumerWidget {
  const OwnerMorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final user = ref.watch(staffSessionProvider).value;
    final businessId = user?.businessId;

    return Scaffold(
      backgroundColor: AppColors.brand,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  const AppLogo(size: 36, onBrand: true),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.appTitle,
                      style: theme.textTheme.titleLarge?.copyWith(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                    color: Colors.white,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
            ),
            if (user != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white,
                      child: Text(
                        _initials(user.name),
                        style: const TextStyle(color: AppColors.brand, fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.businessName ?? l10n.appTitle,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          Text(user.name, style: const TextStyle(color: AppColors.onBrandMuted, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: businessId == null
                  ? Center(
                      child: Text(l10n.ownerNoBusiness, style: const TextStyle(color: Colors.white)),
                    )
                  : AsyncView<BusinessInfo>(
                      value: ref.watch(businessInfoProvider(businessId)),
                      onRetry: () => ref.invalidate(businessInfoProvider(businessId)),
                      builder: (context, info) => RefreshIndicator(
                        onRefresh: () => ref.refresh(businessInfoProvider(businessId).future),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                          children: [
                            _PlanCard(info: info),
                            for (final group in ownerMenu) ...[
                              Padding(
                                padding: const EdgeInsets.fromLTRB(10, 16, 10, 6),
                                child: Text(
                                  group.title(l10n).toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: AppColors.onBrandAccent,
                                  ),
                                ),
                              ),
                              for (final item in group.items) _MenuTile(item: item, enabled: info.hasFeature(item.feature)),
                            ],
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }
}

String planLabel(AppLocalizations l10n, String plan) => switch (plan) {
  'basic' => l10n.planBasic,
  'professional' => l10n.planProfessional,
  _ => l10n.planTrial,
};

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.info});

  final BusinessInfo info;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
        onTap: () => context.push('/owner/subscription'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
          ),
          child: Row(
            children: [
              Icon(
                info.locked ? Icons.lock_outline : Icons.workspace_premium_outlined,
                color: info.locked ? const Color(0xFFFFB4B4) : AppColors.onBrandAccent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.planName(planLabel(l10n, info.plan)),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    if (info.locked)
                      Text(l10n.subscriptionLocked, style: const TextStyle(color: Color(0xFFFFB4B4), fontSize: 12))
                    else if (info.plan == 'trial' && info.trialDaysLeft != null)
                      Text(l10n.trialDaysLeft(info.trialDaysLeft!), style: const TextStyle(color: AppColors.onBrandMuted, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white70),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.item, required this.enabled});

  final OwnerMenuItem item;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = enabled ? AppColors.blueSoft : AppColors.onBrandMuted.withValues(alpha: 0.55);

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: enabled ? () => context.push(item.route) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(item.icon, size: 20, color: enabled ? AppColors.onBrandAccent : color),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  item.label(l10n),
                  style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w500),
                ),
              ),
              if (!enabled) Icon(Icons.lock_outline, size: 16, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

/// Az előfizetés állapota (View) – csak olvasható; a vásárlás és a módosítás a webes felületen történik.
class OwnerSubscriptionPage extends ConsumerWidget {
  const OwnerSubscriptionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final businessId = ref.watch(staffSessionProvider).value?.businessId;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.subscriptionTitle)),
      body: businessId == null
          ? Center(child: Text(l10n.ownerNoBusiness))
          : AsyncView<BusinessInfo>(
              value: ref.watch(businessInfoProvider(businessId)),
              onRetry: () => ref.invalidate(businessInfoProvider(businessId)),
              builder: (context, info) {
                final state = ref.watch(subscriptionStateProvider(businessId)).value;
                final features = info.planFeatures.entries.toList()..sort((a, b) => a.key.compareTo(b.key));

                return ListView(
                  padding: const EdgeInsets.all(AppDimens.pagePadding),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.planName(planLabel(l10n, info.plan)), style: theme.textTheme.titleLarge),
                            const SizedBox(height: 8),
                            if (info.locked)
                              Text(l10n.subscriptionLocked, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
                            if (info.plan == 'trial' && info.trialDaysLeft != null) Text(l10n.trialDaysLeft(info.trialDaysLeft!)),
                            if (state?.currentPeriodEnd != null)
                              Text(l10n.subscriptionRenewsOn(formatDate(context, state!.currentPeriodEnd!))),
                            if (state?.cancelAtPeriodEnd ?? false) Text(l10n.subscriptionCancelsAtEnd),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, color: theme.colorScheme.primary),
                          const SizedBox(width: 10),
                          Expanded(child: Text(l10n.subscriptionManageOnWeb, style: theme.textTheme.bodyMedium)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: Text(l10n.openWebApp),
                      onPressed: () => launchUrl(Uri.parse(AppConfig.webBaseUrl), mode: LaunchMode.externalApplication),
                    ),
                    const SizedBox(height: 24),
                    Text(l10n.subscriptionFeatures, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    for (final f in features)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          f.value ? Icons.check_circle_rounded : Icons.remove_circle_outline,
                          color: f.value ? AppColors.success : theme.disabledColor,
                        ),
                        title: Text(f.key),
                      ),
                  ],
                );
              },
            ),
    );
  }
}
