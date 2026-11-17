import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/staff/viewmodel/staff_session_viewmodel.dart';
import '../providers.dart';

/// Push értesítések (FCM) a vállalkozónak és a munkatársnak – szolgáltatás a ViewModel-ek alatt. Firebase-konfiguráció
/// nélkül (nincs google-services.json / GoogleService-Info.plist) az egész csendben kikapcsolt marad – az app így
/// Firebase nélkül is fut és épül.
///
/// Az engedélyt az első belépés után kérjük ([enableAfterSignIn]); a későbbi indításoknál, ha az engedély már megvan,
/// a token magától újraregisztrálódik ([registerIfAllowed]). A szerver kijelentkezéskor törli az eszközt.
class PushService {
  PushService(this._ref);

  final Ref _ref;
  bool _initialized = false;
  bool _available = false;
  int? _deviceId;
  StreamSubscription<String>? _refreshSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;

  int? get deviceId => _deviceId;

  /// A Firebase indítása; false, ha nincs konfigurálva.
  Future<bool> _ensureInitialized() async {
    if (_initialized) return _available;
    _initialized = true;
    try {
      await Firebase.initializeApp();
      _available = true;
    } catch (e) {
      debugPrint('Push kikapcsolva (Firebase nincs konfigurálva): $e');
    }
    return _available;
  }

  /// Belépés után: engedélykérés, majd a token regisztrálása.
  Future<void> enableAfterSignIn() async {
    if (!await _ensureInitialized()) return;
    final settings = await FirebaseMessaging.instance.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) return;
    await _register();
  }

  /// Indításkor: ha az engedély már megvan, a token (újra)regisztrálása.
  Future<void> registerIfAllowed() async {
    if (!await _ensureInitialized()) return;
    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    if (settings.authorizationStatus == AuthorizationStatus.authorized || settings.authorizationStatus == AuthorizationStatus.provisional) {
      await _register();
    }
  }

  /// Az értesítésre koppintás: foglalás-értesítésnél a foglalás megnyílik (vállalkozónak).
  Future<void> listenForTaps(GoRouter router) async {
    if (!await _ensureInitialized()) return;
    _openedSubscription ??= FirebaseMessaging.onMessageOpenedApp.listen((message) => _open(router, message));

    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _open(router, initial);
  }

  Future<void> _open(GoRouter router, RemoteMessage message) async {
    final id = int.tryParse('${message.data['appointment_id'] ?? ''}');
    if (id == null) return;
    final user = await _ref.read(staffSessionProvider.future);
    if (user != null && user.isOwner) router.push('/owner/appointments/$id');
  }

  Future<void> _register() async {
    // Az eszköz-regisztráció belépett felhasználót kér.
    if (_ref.read(staffSessionProvider).value == null) return;

    // ignore: deprecated_member_use
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null) return;
    await _send(token);

    // ignore: deprecated_member_use
    _refreshSubscription ??= FirebaseMessaging.instance.onTokenRefresh.listen(_send);
  }

  Future<void> _send(String token) async {
    try {
      _deviceId = await _ref.read(deviceRepositoryProvider).register(pushToken: token, platform: Platform.isIOS ? 'ios' : 'android');
    } catch (e) {
      debugPrint('Az eszköz regisztrálása sikertelen: $e');
    }
  }

  /// Kijelentkezéskor: a szerver törli az eszközt a logouttal, itt csak a helyi állapotot nullázzuk.
  void reset() {
    _deviceId = null;
    _refreshSubscription?.cancel();
    _refreshSubscription = null;
  }
}

final pushServiceProvider = Provider<PushService>(PushService.new);
