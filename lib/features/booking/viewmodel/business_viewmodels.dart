import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/booking_repository.dart';
import '../model/booking_models.dart';

/// Egy vállalkozás nyilvános adatlapja (szolgáltatások, munkatársak, kiegészítők); a kulcs a slug.
class BusinessViewModel extends AsyncNotifier<PublicBusiness> {
  BusinessViewModel(this.slug);

  final String slug;

  @override
  Future<PublicBusiness> build() => ref.watch(bookingRepositoryProvider).business(slug);
}

final businessViewModelProvider =
    AsyncNotifierProvider.autoDispose.family<BusinessViewModel, PublicBusiness, String>(BusinessViewModel.new);
