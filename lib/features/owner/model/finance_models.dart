int _int(Object? v) => (v as num?)?.toInt() ?? 0;

DateTime? _date(Object? v) => DateTime.tryParse(v as String? ?? '')?.toLocal();

/// Egy Stripe-kifizetés a vállalkozás bankszámlájára.
class Payout {
  const Payout({required this.id, required this.amountHuf, required this.status, this.arrivalDate});

  final String id;
  final int amountHuf;
  final String status;
  final DateTime? arrivalDate;

  factory Payout.fromJson(Map<String, dynamic> j) => Payout(
    id: j['id'] as String? ?? '',
    amountHuf: _int(j['amount_huf']),
    status: j['status'] as String? ?? '',
    arrivalDate: _date(j['arrival_date']),
  );
}

class PayoutLine {
  const PayoutLine({
    required this.type,
    required this.amountHuf,
    required this.feeHuf,
    required this.netHuf,
    this.description,
    this.created,
  });

  final String type;
  final int amountHuf;
  final int feeHuf;
  final int netHuf;
  final String? description;
  final DateTime? created;

  factory PayoutLine.fromJson(Map<String, dynamic> j) => PayoutLine(
    type: j['type'] as String? ?? '',
    amountHuf: _int(j['amount_huf']),
    feeHuf: _int(j['fee_huf']),
    netHuf: _int(j['net_huf']),
    description: j['description'] as String?,
    created: _date(j['created']),
  );
}

/// A kifizetések áttekintése és a kiválasztott kifizetés tételei.
class PayoutsOverview {
  const PayoutsOverview({
    required this.connected,
    required this.payouts,
    required this.lines,
    required this.grossHuf,
    required this.feeHuf,
    required this.netHuf,
    this.selected,
  });

  final bool connected;
  final List<Payout> payouts;
  final String? selected;
  final List<PayoutLine> lines;
  final int grossHuf;
  final int feeHuf;
  final int netHuf;

  factory PayoutsOverview.fromJson(Map<String, dynamic> j) {
    final detail = (j['detail'] as Map<String, dynamic>?) ?? const {};
    final totals = (detail['totals'] as Map<String, dynamic>?) ?? const {};
    return PayoutsOverview(
      connected: j['connected'] as bool? ?? false,
      selected: j['selected'] as String?,
      payouts: [for (final e in (j['payouts'] as List?) ?? const []) Payout.fromJson(e as Map<String, dynamic>)],
      lines: [for (final e in (detail['lines'] as List?) ?? const []) PayoutLine.fromJson(e as Map<String, dynamic>)],
      grossHuf: _int(totals['gross_huf']),
      feeHuf: _int(totals['fee_huf']),
      netHuf: _int(totals['net_huf']),
    );
  }
}

/// Egy kimaradt (nem kiállított) számla / nyugta, amit újra lehet próbálni.
class MissingDocument {
  const MissingDocument({
    required this.key,
    required this.amountHuf,
    this.type,
    this.date,
    this.customer,
    this.description,
    this.paymentMethod,
  });

  final String key;
  final String? type;
  final DateTime? date;
  final String? customer;
  final String? description;
  final int amountHuf;
  final String? paymentMethod;

  factory MissingDocument.fromJson(Map<String, dynamic> j) => MissingDocument(
    key: j['key'] as String? ?? '',
    type: j['type'] as String?,
    date: _date(j['date']),
    customer: j['customer'] as String?,
    description: j['description'] as String?,
    amountHuf: _int(j['amount_huf']),
    paymentMethod: j['payment_method'] as String?,
  );
}

/// Egy automatikusan kiállított bizonylat (foglalás, bérlet / utalvány vagy termékeladás után) – `GET /invoices/auto-documents`.
class AutoDocument {
  const AutoDocument({
    required this.type,
    required this.id,
    required this.amountHuf,
    this.date,
    this.number,
    this.kind,
    this.role,
    this.cancelled = false,
    this.cancelNumber,
    this.customer,
    this.description,
    this.paymentMethod,
  });

  /// `appointment` | `pass` | `sale`.
  final String type;
  final int id;
  final DateTime? date;
  final String? number;

  /// `invoice` | `receipt`.
  final String? kind;

  /// `full` | `deposit` | `final` (foglalási előleg- és végszámla).
  final String? role;
  final bool cancelled;
  final String? cancelNumber;
  final String? customer;
  final String? description;
  final int amountHuf;
  final String? paymentMethod;

  bool get isReceipt => kind == 'receipt';

  factory AutoDocument.fromJson(Map<String, dynamic> j) => AutoDocument(
    type: j['type'] as String? ?? 'appointment',
    id: _int(j['id']),
    date: _date(j['date']),
    number: j['number'] as String?,
    kind: j['kind'] as String?,
    role: j['role'] as String?,
    cancelled: j['cancelled'] as bool? ?? false,
    cancelNumber: j['cancel_number'] as String?,
    customer: j['customer'] as String?,
    description: j['description'] as String?,
    amountHuf: _int(j['amount_huf']),
    paymentMethod: j['payment_method'] as String?,
  );
}

/// A bizonylat NAV-beküldési állapota (`GET /documents/{típus}/{id}/nav-status`).
class NavStatus {
  const NavStatus({required this.supported, required this.label, required this.level, this.messages = const []});

  /// Lekérdezhető-e egyáltalán (a nyugtáknál és a Számlázz.hu-nál nem).
  final bool supported;

  /// Magyarázó felirat.
  final String label;

  /// `success` | `pending` | `info` | `warning` | `error`.
  final String level;
  final List<String> messages;

  factory NavStatus.fromJson(Map<String, dynamic> j) => NavStatus(
    supported: j['supported'] as bool? ?? false,
    label: j['label'] as String? ?? '',
    level: j['level'] as String? ?? 'info',
    messages: [for (final m in (j['messages'] as List?) ?? const []) '$m'],
  );
}

/// A kintlévőség-kezelés beállításai: fizetési határidő napokban és az automatikus emlékeztetők.
class ReceivableSettings {
  const ReceivableSettings({required this.paymentTermsDays, required this.autoPaymentReminders});

  final int paymentTermsDays;
  final bool autoPaymentReminders;

  factory ReceivableSettings.fromJson(Map<String, dynamic> j) => ReceivableSettings(
    paymentTermsDays: _int(j['payment_terms_days']),
    autoPaymentReminders: j['auto_payment_reminders'] as bool? ?? false,
  );
}
