import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/async_view.dart';
import '../../../shared/flash.dart';
import '../../../shared/format.dart';
import '../../../shared/ui/app_alerts.dart';
import '../model/owner_models.dart';
import '../viewmodel/owner_invoice_viewmodels.dart';
import '../viewmodel/owner_tools_viewmodels.dart';
import '../viewmodel/owner_viewmodels.dart';

/// A vállalkozás számlái (View): szűrő (mind / nyitott / lejárt / kifizetett) és a számlán végezhető műveletek.
class OwnerInvoicesTab extends ConsumerWidget {
  const OwnerInvoicesTab({super.key, required this.businessId});

  final int businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    listenFlash(ref, context, invoiceActionsProvider.select((s) => s.flash));
    final filter = ref.watch(invoiceFilterProvider);
    final filters = ref.read(invoiceFilterProvider.notifier);

    final receivables = ref.watch(ownerDashboardProvider(businessId)).value?.receivables;

    return Column(
      children: [
        // A design szerint felül a kintlévőség és a lejárt számlák összesítője.
        if (receivables != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: _SummaryCard(label: l10n.receivablesTitle, value: formatHuf(context, receivables.outstandingHuf)),
                ),
                Expanded(
                  child: _SummaryCard(
                    label: l10n.invoiceOverdue,
                    value: l10n.kpiInvoiceCount(receivables.overdueCount),
                    danger: receivables.overdueCount > 0,
                  ),
                ),
              ],
            ),
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(12),
          child: Row(
            spacing: 8,
            children: [
              for (final (value, label) in [
                (null, l10n.invoiceAll),
                ('unpaid', l10n.invoiceUnpaid),
                ('overdue', l10n.invoiceOverdue),
                ('paid', l10n.invoicePaid),
              ])
                ChoiceChip(label: Text(label), selected: filter == value, onSelected: (_) => filters.select(value)),
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: Text(l10n.newInvoice),
                onPressed: () => context.push('/owner/invoices/new'),
              ),
              ActionChip(
                avatar: const Icon(Icons.tune_rounded, size: 18),
                label: Text(l10n.receivableSettingsTitle),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => _ReceivableSettingsSheet(businessId: businessId),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: AsyncView<List<InvoiceItem>>(
            value: ref.watch(invoicesProvider(businessId)),
            onRetry: () => ref.invalidate(invoicesProvider(businessId)),
            builder: (context, invoices) => RefreshIndicator(
              onRefresh: () => ref.refresh(invoicesProvider(businessId).future),
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  if (invoices.isEmpty) Text(l10n.nothingYet),
                  for (final invoice in invoices) _InvoiceTile(invoice: invoice, businessId: businessId),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A kintlévőség-kezelés beállításai (alsó lap): fizetési határidő napokban és az automatikus fizetési emlékeztetők.
class _ReceivableSettingsSheet extends ConsumerStatefulWidget {
  const _ReceivableSettingsSheet({required this.businessId});

  final int businessId;

  @override
  ConsumerState<_ReceivableSettingsSheet> createState() => _ReceivableSettingsSheetState();
}

class _ReceivableSettingsSheetState extends ConsumerState<_ReceivableSettingsSheet> {
  final _days = TextEditingController();
  bool _auto = false;
  bool _loaded = false;

  @override
  void dispose() {
    _days.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final days = int.tryParse(_days.text.trim());
    if (days == null || days < 0 || days > 365) return;
    final navigator = Navigator.of(context);
    final ok = await ref
        .read(receivableSettingsActionsProvider.notifier)
        .save(widget.businessId, paymentTermsDays: days, autoPaymentReminders: _auto);
    if (ok) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    listenFlash(ref, context, receivableSettingsActionsProvider.select((s) => s.flash));
    final busy = ref.watch(receivableSettingsActionsProvider.select((s) => s.busy));
    final settings = ref.watch(receivableSettingsProvider(widget.businessId));

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: settings.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) =>
              TextButton(onPressed: () => ref.invalidate(receivableSettingsProvider(widget.businessId)), child: Text(l10n.retry)),
          data: (s) {
            if (!_loaded) {
              _loaded = true;
              _days.text = '${s.paymentTermsDays}';
              _auto = s.autoPaymentReminders;
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.receivableSettingsTitle, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                TextField(
                  controller: _days,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.receivableTermsDays),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.receivableAutoReminders),
                  value: _auto,
                  onChanged: (v) => setState(() => _auto = v),
                ),
                const SizedBox(height: 8),
                FilledButton(onPressed: busy ? null : _save, child: Text(l10n.save)),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Kis összesítő kártya a számlák fölött (címke + érték).
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value, this.danger = false});

  final String label;
  final String value;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium?.copyWith(color: danger ? AppColors.danger : theme.colorScheme.onSurfaceVariant)),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 19),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _InvoiceTile extends ConsumerWidget {
  const _InvoiceTile({required this.invoice, required this.businessId});

  final InvoiceItem invoice;
  final int businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final actions = ref.read(invoiceActionsProvider.notifier);
    final overdue = invoice.paymentState == 'overdue';

    final subtitle = [
      if (invoice.customerName != null) invoice.customerName!,
      if (invoice.isPaid && invoice.paidAt != null) l10n.paidOn(formatDate(context, invoice.paidAt!)),
      if (!invoice.isPaid && invoice.dueDate != null) l10n.dueOn(formatDate(context, invoice.dueDate!)),
      if (invoice.reminderCount > 0) l10n.remindersSent(invoice.reminderCount),
    ].join('\n');

    return Card(
      child: ListTile(
        isThreeLine: subtitle.contains('\n'),
        title: Text('${invoice.number} · ${formatHuf(context, invoice.totalHuf)}'),
        subtitle: Text(subtitle),
        trailing: invoice.cancelled
            ? Text(l10n.invoiceCancelled)
            : Text(
                invoice.isPaid ? l10n.invoicePaid : (overdue ? l10n.invoiceOverdue : l10n.invoiceUnpaid),
                style: TextStyle(color: overdue ? theme.colorScheme.error : null),
              ),
        onTap: invoice.cancelled
            ? null
            : () => showModalBottomSheet<void>(
                context: context,
                showDragHandle: true,
                builder: (sheetContext) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!invoice.isPaid) ...[
                        for (final (method, label) in [
                          ('cash', l10n.payMethodCash),
                          ('card', l10n.payMethodCard),
                          ('transfer', l10n.payMethodTransfer),
                        ])
                          ListTile(
                            leading: const Icon(Icons.check_circle_outline),
                            title: Text(l10n.markPaidWith(label)),
                            onTap: () {
                              Navigator.pop(sheetContext);
                              actions.markPaid(businessId, invoice.id, method);
                            },
                          ),
                        ListTile(
                          leading: const Icon(Icons.mail_outline),
                          title: Text(l10n.sendReminder),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            actions.remind(businessId, invoice.id);
                          },
                        ),
                      ] else
                        ListTile(
                          leading: const Icon(Icons.undo),
                          title: Text(l10n.markUnpaid),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            actions.markUnpaid(businessId, invoice.id);
                          },
                        ),
                      ListTile(
                        leading: const Icon(Icons.picture_as_pdf_outlined),
                        title: Text(l10n.docOpenPdf),
                        onTap: () async {
                          Navigator.pop(sheetContext);
                          final viewModel = ref.read(documentActionsProvider.notifier);
                          final ok = await viewModel.openPdf(businessId, 'standalone', invoice.id, invoice.number);
                          if (ok && viewModel.pdfNotOpened && context.mounted) {
                            showToast(context, l10n.docPdfFailed, kind: AlertKind.warning);
                          }
                        },
                      ),
                      ListTile(
                        leading: Icon(Icons.block_outlined, color: theme.colorScheme.error),
                        title: Text(l10n.docCancel, style: TextStyle(color: theme.colorScheme.error)),
                        onTap: () async {
                          Navigator.pop(sheetContext);
                          final confirmed = await showConfirmAlert(
                            context,
                            title: l10n.docCancelTitle,
                            message: invoice.number,
                            confirmLabel: l10n.docCancel,
                            destructive: true,
                            icon: Icons.block_outlined,
                          );
                          if (!confirmed) return;
                          await ref
                              .read(documentActionsProvider.notifier)
                              .cancel(
                                businessId,
                                'standalone',
                                invoice.id,
                                null,
                                onDone: () => ref.invalidate(invoicesProvider(businessId)),
                              );
                        },
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
