import 'package:kalenda_mobile/core/api/api_client.dart';
import 'package:kalenda_mobile/features/app_gate/data/app_config_repository.dart';

/// Hálózat nélküli API-kliens a fake repository-khoz (a hívásokat a fake felülírja, ide nem jut el kérés).
ApiClient offlineClient() => ApiClient(readStaffToken: () async => null);

class FakeAppConfigRepository extends AppConfigRepository {
  FakeAppConfigRepository(this.version) : super(offlineClient());

  final String version;

  @override
  Future<String> installedVersion() async => version;
}
