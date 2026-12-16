import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/async_view.dart';
import '../../../shared/flash.dart';
import '../../../shared/format.dart';
import '../../../shared/ui/app_alerts.dart';
import '../../../shared/ui/empty_state.dart';
import '../../staff/viewmodel/staff_session_viewmodel.dart';
import '../model/finance_models.dart';
import '../viewmodel/owner_tools_viewmodels.dart';
import 'owner_appointment_page.dart' show paymentMethodLabel;

/// Az automatikusan kiállított bizonylatok (View): foglalás, bérlet / utalvány és termékeladás után készült számlák és
/// nyugták. Koppintásra: PDF megnyitása, NAV-állapot lekérdezése, sztornó.
class OwnerAutoDocumentsPage extends ConsumerWidget {
  const OwnerAutoDocumentsPage({super.key});

  String _typeLabel(AppLocalizations l10n, String type) => switch (type) {
    'pass' => l10n.autoDocTypePass,
    'sale' => l10n.autoDocTypeSale,
    _ => l10n.autoDocTypeAppointment,
  };

  Future<void> _openMenu(BuildContext context, WidgetRef ref, int businessId, AutoDocument d) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final actions = ref.read(documentActionsProvider.notifier);

    Widget tile(IconData icon, String label, VoidCallback onTap, {Color? color}) => ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(color: color)),
      onTap: onTap,
    );

    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            tile(Icons.picture_as_pdf_outlined, l10n.docOpenPdf, () async {
              Navigator.pop(sheetContext);
              final ok = await actions.openPdf(businessId, d.type, d.id, d.number ?? 'bizonylat');
              if (ok && actions.pdfNotOpened && context.mounted) showToast(context, l10n.docPdfFailed, kind: AlertKind.warning);
            }),
            tile(Icons.verified_outlined, l10n.navStatusAction, () async {
              Navigator.pop(sheetContext);
              final status = await actions.navStatus(businessId, d.type, d.id);
              if (status != null && context.mounted) await _showNavStatus(context, status);
            }),
            if (!d.cancelled)
              tile(Icons.block_outlined, l10n.docCancel, () async {
                Navigator.pop(sheetContext);
                await _cancel(context, ref, businessId, d);
              }, color: theme.colorScheme.error),
          ],
        ),
      ),
    );
  }

  Future<void> _showNavStatus(BuildContext context, NavStatus status) {
    final l10n = AppLocalizations.of(context);
    final color = switch (status.level) {
      'success' => AppColors.success,
      'error' => AppColors.danger,
      'warning' || 'pending' => AppColors.warning,
      _ => Theme.of(context).colorScheme.onSurfaceVariant,
    };

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.navStatusTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              status.label,
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
            for (final m in status.messages) Padding(padding: const EdgeInsets.only(top: 6), child: Text(m)),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(l10n.closeButton))],
      ),
    );
  }

  /// A sztornó indoklást kér; sikernél frissül a lista.
  Future<void> _cancel(BuildContext context, WidgetRef ref, int businessId, AutoDocument d) async {
    final l10n = AppLocalizations.of(context);
    final reason = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.docCancelTitle),
        content: TextField(
          controller: reason,
          decoration: InputDecoration(labelText: l10n.docCancelReason),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(l10n.dialogCancel)),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(l10n.docCancel)),
        ],
      ),
    );
    final text = reason.text.trim();
    reason.dispose();
    if (confirmed != true) return;
    await ref
        .read(documentActionsProvider.notifier)
        .cancel(businessId, d.type, d.id, text, onDone: () => ref.invalidate(autoDocumentsProvider(businessId)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final businessId = ref.watch(staffSessionProvider).value?.businessId;
    listenFlash(ref, context, documentActionsProvider.select((s) => s.flash));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.ownerAutoDocuments)),
      body: businessId == null
          ? Center(child: Text(l10n.ownerNoBusiness))
          : AsyncView<List<AutoDocument>>(
              value: ref.watch(autoDocumentsProvider(businessId)),
              onRetry: () => ref.invalidate(autoDocumentsProvider(businessId)),
              builder: (context, docs) => RefreshIndicator(
                onRefresh: () => ref.refresh(autoDocumentsProvider(businessId).future),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        l10n.autoDocumentsIntro,
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                    if (docs.isEmpty) EmptyNote(l10n.nothingYet, icon: Icons.receipt_long_outlined),
                    for (final d in docs)
                      Card(
                        child: Opacity(
                          opacity: d.cancelled ? 0.6 : 1,
                          child: ListTile(
                            isThreeLine: true,
                            leading: Icon(d.isReceipt ? Icons.receipt_outlined : Icons.description_outlined),
                            title: Text(
                              [d.isReceipt ? l10n.docReceipt : l10n.docInvoice, ?d.number].join(' · '),
                              style: TextStyle(decoration: d.cancelled ? TextDecoration.lineThrough : null),
                            ),
                            subtitle: Text(
                              [
                                [_typeLabel(l10n, d.type), ?d.description].join(' · '),
                                [if (d.date != null) formatDate(context, d.date!), ?d.customer].join(' · '),
                                if (d.cancelled) l10n.docCancelled,
                              ].where((s) => s.isNotEmpty).join('\n'),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(formatHuf(context, d.amountHuf), style: theme.textTheme.titleSmall),
                                if (d.paymentMethod != null)
                                  Text(paymentMethodLabel(l10n, d.paymentMethod), style: theme.textTheme.bodySmall),
                              ],
                            ),
                            onTap: () => _openMenu(context, ref, businessId, d),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
