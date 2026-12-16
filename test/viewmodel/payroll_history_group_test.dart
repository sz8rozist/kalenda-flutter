import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalenda_mobile/core/api/api_client.dart';
import 'package:kalenda_mobile/features/owner/data/operations_repository.dart';
import 'package:kalenda_mobile/features/owner/data/owner_repository.dart';
import 'package:kalenda_mobile/features/owner/model/customer_detail.dart';
import 'package:kalenda_mobile/features/owner/viewmodel/operations_viewmodels.dart';
import 'package:kalenda_mobile/features/owner/viewmodel/owner_manage_viewmodels.dart';

ApiClient _api() => ApiClient(readStaffToken: () async => null, onUnauthorized: (_) {});

class _FakeOperations extends OperationsRepository {
  _FakeOperations() : super(_api());

  final calls = <String>[];
  bool bookFails = false;

  @override
  Future<void> updateGroupSession(
    int businessId,
    int id, {
    required int capacity,
    int? priceHuf,
    String? notes,
    DateTime? date,
    String? time,
  }) async => calls.add('update:$id:$capacity:$priceHuf:$notes:${date == null ? '-' : '${date.month}/${date.day}'}:$time');

  @override
  Future<({int created, int skipped})> bookPayrollExpenses(int businessId, DateTime month) async {
    if (bookFails) throw StateError('lezárt hónap');
    calls.add('book:${month.year}-${month.month}');
    return (created: 2, skipped: 1);
  }
}

class _FakeOwner extends OwnerRepository {
  _FakeOwner() : super(_api());

  final pagesRequested = <int>[];

  @override
  Future<CustomerVisitPage> customerVisits(int businessId, int customerId, int page) async {
    pagesRequested.add(page);
    return CustomerVisitPage(
      visits: [CustomerVisit(id: page * 10 + 1, startsAt: DateTime(2026, 12, 1 + page), status: 'completed', serviceName: 'Hajvágás')],
      hasMore: page < 1,
    );
  }
}

void main() {
  late _FakeOperations operations;
  late _FakeOwner owner;
  late ProviderContainer container;

  setUp(() {
    operations = _FakeOperations();
    owner = _FakeOwner();
    container = ProviderContainer(
      overrides: [operationsRepositoryProvider.overrideWithValue(operations), ownerRepositoryProvider.overrideWithValue(owner)],
    );
    addTearDown(container.dispose);
  });

  group('munkaidő-bérek könyvelése', () {
    test('a felvett és a már meglévő tételek száma visszajön', () async {
      final result = await container.read(operationsActionsProvider.notifier).bookPayroll(1, DateTime(2026, 11, 14));

      expect(result?.created, 2);
      expect(result?.skipped, 1);
      expect(operations.calls, ['book:2026-11']);
    });

    test('hibánál null jön, a hiba a flash-ben marad', () async {
      operations.bookFails = true;
      container.listen(operationsActionsProvider, (_, _) {});

      final result = await container.read(operationsActionsProvider.notifier).bookPayroll(1, DateTime(2026, 11));

      expect(result, isNull);
      expect(container.read(operationsActionsProvider).flash?.error, isNotNull);
    });
  });

  group('csoportos alkalom módosítása', () {
    test('a férőhely, az ár és a megjegyzés mellett az időpont is elmegy, ha meg van adva', () async {
      final ok = await container
          .read(operationsActionsProvider.notifier)
          .updateGroupSession(1, 4, capacity: 12, priceHuf: 2500, notes: 'hozz törölközőt', date: DateTime(2026, 12, 20), time: '18:30');

      expect(ok, isTrue);
      expect(operations.calls, ['update:4:12:2500:hozz törölközőt:12/20:18:30']);
    });

    test('jelentkezővel az időpont nélkül megy a módosítás', () async {
      await container.read(operationsActionsProvider.notifier).updateGroupSession(1, 4, capacity: 8);

      expect(operations.calls, ['update:4:8:null:null:-:null']);
    });
  });

  group('ügyfél-előzmények', () {
    test('az első oldal betöltődik, a következő hozzáfűződik, a végén nincs több', () async {
      const key = (businessId: 1, customerId: 5);
      final first = await container.read(customerVisitsProvider(key).future);
      expect(first.visits.length, 1);
      expect(first.hasMore, isTrue);

      await container.read(customerVisitsProvider(key).notifier).loadMore();
      final all = container.read(customerVisitsProvider(key)).value!;

      expect(all.visits.map((v) => v.id), [1, 11]);
      expect(all.hasMore, isFalse);
      expect(owner.pagesRequested, [0, 1]);

      await container.read(customerVisitsProvider(key).notifier).loadMore();
      expect(owner.pagesRequested, [0, 1]); // nincs több oldal, nem kér újat
    });

    test('a lapozás adata camelCase és snake_case kulcsokkal is értelmezhető', () {
      Map<String, dynamic> body(String key) => {
        'appointments': {
          'content': [
            {'id': 1, 'starts_at': '2026-12-01T10:00:00', 'status': 'confirmed', 'service_name': 'Hajvágás', 'price_huf': 5000},
          ],
          'page': {'number': 0, key: 3},
        },
      };

      expect(CustomerVisitPage.fromJson(body('totalPages')).hasMore, isTrue);
      expect(CustomerVisitPage.fromJson(body('total_pages')).hasMore, isTrue);
      final single = CustomerVisitPage.fromJson({
        'appointments': {
          'content': [],
          'page': {'number': 0, 'totalPages': 1},
        },
      });
      expect(single.hasMore, isFalse);
      expect(CustomerVisitPage.fromJson(body('totalPages')).visits.single.priceHuf, 5000);
    });
  });
}
