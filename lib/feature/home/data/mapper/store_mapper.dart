import 'package:spiskalica/core/presentation/utils/app_database.dart';
import 'package:spiskalica/feature/home/domain/model/store_model.dart';

class StoreMapper {
  const new();

  StoreModel toDomain(StoreTableData data, {int cartProductCount = 0}) {
    return StoreModel(
      id: data.id,
      storeName: data.storeName,
      currency: data.currency,
      previousShoppingAmountSpent: data.previousShoppingAmountSpent,
      previousShoppingArticlesBought: data.previousShoppingArticlesBought,
      previousShoppingDate: data.previousShoppingDate,
      isShopping: data.isShopping,
      cartProductCount: cartProductCount,
    );
  }

  /// Maps stores, taking each one's cart size from [cartProductCounts], keyed by store id.
  List<StoreModel> toDomainList(List<StoreTableData> data, {Map<int, int> cartProductCounts = const {}}) =>
      data.map((store) => toDomain(store, cartProductCount: cartProductCounts[store.id] ?? 0)).toList();
}
