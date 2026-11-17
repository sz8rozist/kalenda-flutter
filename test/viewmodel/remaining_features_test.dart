import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalenda_mobile/core/api/api_client.dart';
import 'package:kalenda_mobile/core/files/document_opener.dart';
import 'package:kalenda_mobile/core/files/image_picker_gateway.dart';
import 'package:kalenda_mobile/features/owner/data/owner_tools_repository.dart';
import 'package:kalenda_mobile/features/owner/model/misc_models.dart';
import 'package:kalenda_mobile/features/owner/viewmodel/owner_tools_viewmodels.dart';

ApiClient _api() => ApiClient(readStaffToken: () async => null, onUnauthorized: (_) {});

class _FakeTools extends OwnerToolsRepository {
  _FakeTools() : super(_api());

  final calls = <String>[];

  @override
  Future<DownloadedFile> accountingDownload(int businessId, DateTime month) async =>
      const DownloadedFile(bytes: [1, 2], name: 'konyveles.zip');

  @override
  Future<DownloadedFile> expensesExport(int businessId) async => const DownloadedFile(bytes: [3], name: 'koltsegek.csv');

  @override
  Future<int> createLeave(
    int businessId, {
    int? staffId,
    required DateTime from,
    required DateTime to,
    String? reason,
    bool cancelAffected = false,
  }) async {
    calls.add('leave:$staffId:$cancelAffected');
    return 3;
  }

  @override
  Future<void> uploadExpenseReceipt(int businessId, int expenseId, String filePath) async => calls.add('receipt:$expenseId:$filePath');
}

class _Opener extends DocumentOpener {
  _Opener(this.result);

  final bool result;
  final opened = <String>[];

  @override
  Future<bool> open(Uint8List bytes, String fileName) async {
    opened.add('$fileName:${bytes.length}');
    return result;
  }
}

class _Picker extends ImagePickerGateway {
  const _Picker();

  @override
  Future<String?> pickFromGallery() async => '/tmp/receipt.jpg';
}

void main() {
  test('az export letöltődik és a fájlnévvel megnyílik; megjegyzi, ha nincs megjelenítő', () async {
    final opener = _Opener(false);
    final container = ProviderContainer(
      overrides: [ownerToolsRepositoryProvider.overrideWithValue(_FakeTools()), documentOpenerProvider.overrideWithValue(opener)],
    );
    addTearDown(container.dispose);
    final actions = container.read(ownerMiscActionsProvider.notifier);

    expect(await actions.exportAccounting(1, DateTime(2026, 10)), isTrue);
    expect(await actions.exportExpenses(1), isTrue);

    expect(opener.opened, ['konyveles.zip:2', 'koltsegek.csv:1']);
    expect(actions.fileNotOpened, isTrue);
  });

  test('a szabadság felvétele megjegyzi az érintett foglalásokat; a bizonylat a kiválasztott képpel megy fel', () async {
    final tools = _FakeTools();
    final container = ProviderContainer(
      overrides: [ownerToolsRepositoryProvider.overrideWithValue(tools), imagePickerProvider.overrideWithValue(const _Picker())],
    );
    addTearDown(container.dispose);
    final actions = container.read(ownerMiscActionsProvider.notifier);

    await actions.createLeave(1, from: DateTime(2026, 12, 24), to: DateTime(2026, 12, 26), cancelAffected: true);
    await actions.uploadReceipt(1, 8);

    expect(actions.lastAffected, 3);
    expect(tools.calls, ['leave:null:true', 'receipt:8:/tmp/receipt.jpg']);
  });

  test('a letöltési fájlnév a Content-Disposition fejlécből jön, hiányában az alapértelmezett', () {
    expect(DownloadedFile.nameFrom('attachment; filename="munkaido-2026-11.csv"', 'x.csv'), 'munkaido-2026-11.csv');
    expect(DownloadedFile.nameFrom("attachment; filename*=UTF-8''k%C3%B6lts%C3%A9g.csv", 'x.csv'), 'költség.csv');
    expect(DownloadedFile.nameFrom(null, 'alap.csv'), 'alap.csv');
  });

  test('a szabadság és az értesítés a válaszból épül', () {
    expect(OwnerLeave.fromJson(<String, dynamic>{'id': 1, 'date_from': '2026-12-24', 'date_to': '2026-12-26'}).affectedCount, 0);
    expect(
      NotificationListing.fromJson(<String, dynamic>{
        'notifications': [
          <String, dynamic>{'id': 1, 'message': 'Új foglalás', 'read_at': null},
        ],
        'unread_count': 1,
      }).notifications.single.isRead,
      isFalse,
    );
  });
}
