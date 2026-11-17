import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/storage/local_prefs.dart';
import '../../../core/providers.dart';
import '../model/booking_models.dart';

/// A vállalkozás nyilvános adatlapja (`/public/businesses/{slug}`), offline gyorsítótárral.
class BookingRepository {
  BookingRepository(this._api, [this._prefs]);

  final ApiClient _api;
  final Future<SharedPreferences?> Function()? _prefs;

  /// A vállalkozás nyilvános adatlapja. Sikeres lekérdezés után elmentjük az eszközre; ha nincs hálózat, az utolsó mentett
  /// állapotot adjuk vissza (árak, szolgáltatások offline is látszanak). A foglalás természetesen hálózatot igényel.
  Future<PublicBusiness> business(String slug) async {
    try {
      final response = await _api.call((d) => d.get('/public/businesses/$slug'));
      final data = response.data as Map<String, dynamic>;
      await _saveBusiness(slug, data);
      return PublicBusiness.fromJson(data);
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      final cached = await _loadBusiness(slug);
      if (cached == null) rethrow;
      return cached;
    }
  }

  static const _cacheIndexKey = 'business_cache_index';
  static const _cacheLimit = 10;

  String _cacheKey(String slug) => 'business_cache_$slug';

  Future<void> _saveBusiness(String slug, Map<String, dynamic> data) async {
    try {
      final prefs = await _prefs?.call();
      if (prefs == null) return;
      await prefs.setString(_cacheKey(slug), jsonEncode(data));
      // A legutóbbi néhány vállalkozást tartjuk meg; a régebbieket töröljük, hogy ne nőjön a tár.
      final index = [slug, ...?prefs.getStringList(_cacheIndexKey)?.where((s) => s != slug)];
      for (final old in index.skip(_cacheLimit)) {
        await prefs.remove(_cacheKey(old));
      }
      await prefs.setStringList(_cacheIndexKey, index.take(_cacheLimit).toList());
    } catch (_) {
      // A gyorsítótár csak segítség, a mentés hibája nem állhat a lekérdezés útjába.
    }
  }

  Future<PublicBusiness?> _loadBusiness(String slug) async {
    try {
      final raw = (await _prefs?.call())?.getString(_cacheKey(slug));
      return raw == null ? null : PublicBusiness.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}

final bookingRepositoryProvider = Provider<BookingRepository>(
  (ref) => BookingRepository(ref.watch(apiClientProvider), () => ref.read(localPrefsProvider.future)),
);
