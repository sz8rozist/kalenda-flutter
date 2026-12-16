import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalenda_mobile/core/api/api_client.dart';
import 'package:kalenda_mobile/features/owner/data/inventory_repository.dart';
import 'package:kalenda_mobile/features/owner/data/owner_repository.dart';
import 'package:kalenda_mobile/features/owner/data/owner_tools_repository.dart';
import 'package:kalenda_mobile/features/owner/data/settings_repository.dart';
import 'package:kalenda_mobile/features/owner/model/finance_models.dart';
import 'package:kalenda_mobile/features/owner/model/inventory_models.dart';
import 'package:kalenda_mobile/features/owner/model/settings_models.dart';
import 'package:kalenda_mobile/features/owner/viewmodel/inventory_viewmodels.dart';
import 'package:kalenda_mobile/features/owner/viewmodel/owner_invoice_viewmodels.dart';
import 'package:kalenda_mobile/features/owner/viewmodel/owner_tools_viewmodels.dart';
import 'package:kalenda_mobile/features/owner/viewmodel/settings_viewmodels.dart';

ApiClient _api() => ApiClient(readStaffToken: () async => null, onUnauthorized: (_) {});

class _FakeInventory extends InventoryRepository {
  _FakeInventory() : super(_api());

  final calls = <String>[];
  bool suggestionsFail = false;

  @override
  Future<List<OrderSuggestion>> suggestions(int businessId, int supplierId) async {
    if (suggestionsFail) throw StateError('suggestions');
    calls.add('suggestions:$supplierId');
    return const [OrderSuggestion(productId: 4, description: 'Sampon', quantity: 6, unitCostHuf: 900)];
  }

  @override
  Future<void> updateOrder(
    int businessId,
    int orderId, {
    required int supplierId,
    required List<({int? productId, String description, int quantity, int unitCostHuf})> lines,
    DateTime? expectedDate,
    String? note,
  }) async => calls.add('update:$orderId:$supplierId:${lines.map((l) => '${l.productId}/${l.quantity}').join(',')}:$note');

  @override
  Future<List<PurchaseOrder>> orders(int businessId) async => const [];

  @override
  Future<List<Product>> products(int businessId, {String? search, bool lowStockOnly = false}) async => const [];

  @override
  Future<List<Supplier>> suppliers(int businessId) async => const [];
}

class _FakeTools extends OwnerToolsRepository {
  _FakeTools() : super(_api());

  @override
  Future<NavStatus> navStatus(int businessId, String type, int documentId) async =>
      NavStatus(supported: true, label: 'A NAV-nak sikeresen továbbítva', level: 'success', messages: ['$type:$documentId']);
}

class _FakeSettings extends SettingsRepository {
  _FakeSettings() : super(_api());

  final calls = <String>[];

  @override
  Future<List<InvoiceBlock>> billingoBlocks(int businessId, {String? apiKey}) async {
    calls.add('blocks:$apiKey');
    return const [InvoiceBlock(id: 7, label: 'Fő tömb (SZ)', type: 'invoice')];
  }

  @override
  Future<void> testSzamlazz(int businessId, {String? agentKey}) async {
    calls.add('test:$agentKey');
    if (agentKey == 'rossz') throw StateError('A kulcs ellenőrzése sikertelen');
  }
}

class _FakeOwner extends OwnerRepository {
  _FakeOwner() : super(_api());

  final calls = <String>[];

  @override
  Future<ReceivableSettings> receivableSettings(int businessId) async =>
      const ReceivableSettings(paymentTermsDays: 8, autoPaymentReminders: false);

  @override
  Future<void> saveReceivableSettings(int businessId, {required int paymentTermsDays, required bool autoPaymentReminders}) async =>
      calls.add('receivable:$paymentTermsDays:$autoPaymentReminders');
}

void main() {
  late _FakeInventory inventory;
  late _FakeSettings settings;
  late _FakeOwner owner;
  late ProviderContainer container;

  setUp(() {
    inventory = _FakeInventory();
    settings = _FakeSettings();
    owner = _FakeOwner();
    container = ProviderContainer(
      overrides: [
        inventoryRepositoryProvider.overrideWithValue(inventory),
        ownerToolsRepositoryProvider.overrideWithValue(_FakeTools()),
        settingsRepositoryProvider.overrideWithValue(settings),
        ownerRepositoryProvider.overrideWithValue(owner),
      ],
    );
    addTearDown(container.dispose);
  });

  group('beszerzés', () {
    test('a rendelési javaslat a beszállítóé, és termékhez kötött tételeket ad', () async {
      final result = await container.read(inventoryActionsProvider.notifier).suggestions(1, 3);

      expect(inventory.calls, ['suggestions:3']);
      expect(result.single.productId, 4);
      expect(result.single.quantity, 6);
    });

    test('a javaslat hibájánál üres lista jön, és a hiba a flash-ben marad', () async {
      inventory.suggestionsFail = true;
      container.listen(inventoryActionsProvider, (_, _) {});

      final result = await container.read(inventoryActionsProvider.notifier).suggestions(1, 3);

      expect(result, isEmpty);
      expect(container.read(inventoryActionsProvider).flash?.error, isNotNull);
    });

    test('a rendelés módosítása a termék-azonosítókat és a megjegyzést is elküldi', () async {
      final ok = await container
          .read(inventoryActionsProvider.notifier)
          .updateOrder(
            1,
            9,
            supplierId: 3,
            lines: [
              (productId: 4, description: 'Sampon', quantity: 6, unitCostHuf: 900),
              (productId: null, description: 'Egyéb', quantity: 1, unitCostHuf: 100),
            ],
            note: 'sürgős',
          );

      expect(ok, isTrue);
      expect(inventory.calls, ['update:9:3:4/6,null/1:sürgős']);
    });
  });

  group('számlázás', () {
    test('a NAV-állapot a bizonylat típusával és azonosítójával kérdeződik le', () async {
      final status = await container.read(documentActionsProvider.notifier).navStatus(1, 'pass', 12);

      expect(status?.supported, isTrue);
      expect(status?.level, 'success');
      expect(status?.messages, ['pass:12']);
    });

    test('a kintlévőség-beállítások mentése a határidőt és az emlékeztetőt küldi', () async {
      final ok = await container.read(receivableSettingsActionsProvider.notifier).save(1, paymentTermsDays: 15, autoPaymentReminders: true);

      expect(ok, isTrue);
      expect(owner.calls, ['receivable:15:true']);
      expect((await container.read(receivableSettingsProvider(1).future)).paymentTermsDays, 8);
    });

    test('a Billingo-tömbök betöltése a beírt kulccsal megy, a Számlázz-teszt hibája false', () async {
      final actions = container.read(settingsActionsProvider.notifier);
      container.listen(settingsActionsProvider, (_, _) {});

      final blocks = await actions.loadBillingoBlocks(1, apiKey: 'kulcs');
      expect(blocks.single.id, 7);

      expect(await actions.testSzamlazz(1, agentKey: 'jo'), isTrue);
      expect(await actions.testSzamlazz(1, agentKey: 'rossz'), isFalse);
      expect(settings.calls, ['blocks:kulcs', 'test:jo', 'test:rossz']);
    });
  });

  group('modellek', () {
    test('az automatikus bizonylat és a NAV-állapot a válaszból épül', () {
      final doc = AutoDocument.fromJson({
        'type': 'sale',
        'id': 5,
        'date': '2026-12-01T10:00:00',
        'cancelled': true,
        'cancel_number': 'ST-1',
        'kind': 'receipt',
        'number': 'NY-9',
        'amount_huf': 4500,
        'payment_method': 'card',
        'customer': 'Éva',
        'description': 'Sampon',
      });
      final nav = NavStatus.fromJson({'supported': false, 'label': 'Nem kérdezhető le', 'level': 'info', 'messages': []});

      expect(doc.isReceipt, isTrue);
      expect(doc.cancelled, isTrue);
      expect(doc.amountHuf, 4500);
      expect(doc.type, 'sale');
      expect(nav.supported, isFalse);
      expect(nav.label, 'Nem kérdezhető le');
    });

    test('a rendelésen megjelenik a beszállító azonosítója', () {
      final order = PurchaseOrder.fromJson({'id': 2, 'supplier_id': 3, 'status': 'draft', 'total_huf': 5400, 'items': []});

      expect(order.supplierId, 3);
      expect(order.isOpen, isTrue);
    });
  });
}
