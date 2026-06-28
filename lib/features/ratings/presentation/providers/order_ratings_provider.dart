import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../data/datasources/merchant_ratings_data_source.dart';
import '../../domain/entities/order_rating.dart';

final merchantRatingsDataSourceProvider = Provider<MerchantRatingsDataSource>(
  (ref) => MerchantRatingsDataSource(ref.watch(apiClientProvider)),
);

final orderRatingsProvider = FutureProvider.autoDispose
    .family<List<OrderRating>, String>((ref, orderId) async {
  final ds = ref.watch(merchantRatingsDataSourceProvider);
  return ds.getOrderRatings(orderId);
});
