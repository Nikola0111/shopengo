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

  List<StoreModel> toDomainList(List<({StoreTableData store, int cartProductCount})> data) =>
      data.map((row) => toDomain(row.store, cartProductCount: row.cartProductCount)).toList();
}
