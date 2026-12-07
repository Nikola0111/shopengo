import 'package:drift/drift.dart';
import 'package:drift/extensions/native.dart';
import 'package:spiskalica/core/presentation/utils/app_database.dart';

class StoreDatasource {
  const new(this._database);
  final AppDatabase _database;

  /// Every store, with how many products are in its cart.
  Future<List<({StoreTableData store, int cartProductCount})>> getAllStores() => _getStoresWithCartCounts();

  /// Stores whose name contains [query], ignoring case, with how many products are in their cart.
  Future<List<({StoreTableData store, int cartProductCount})>> searchByQuery(String query) =>
      _getStoresWithCartCounts(query: query);

  /// Left joins the cart, so stores with an empty cart are counted as 0.
  ///
  /// Filters by name with drift's [DriftNativeStringExtensions.containsCase], which, unlike `LIKE`, ignores the case
  /// of non-English letters such as č and š too.
  Future<List<({StoreTableData store, int cartProductCount})>> _getStoresWithCartCounts({String? query}) async {
    final stores = _database.storeTable;
    final cart = _database.cartItemTable;
    final cartProductCount = cart.productId.count();
    final select = _database.select(stores).join([leftOuterJoin(cart, cart.storeId.equalsExp(stores.id))])
      ..addColumns([cartProductCount])
      ..groupBy([stores.id])
      ..orderBy([OrderingTerm.asc(stores.id)]);
    if (query != null && query.isNotEmpty) {
      select.where(stores.storeName.containsCase(query));
    }
    final rows = await select.get();
    return [
      for (final row in rows) (store: row.readTable(stores), cartProductCount: row.read(cartProductCount) ?? 0),
    ];
  }

  Future<StoreTableData> getStore(int storeId) =>
      (_database.select(_database.storeTable)..where((t) => t.id.equals(storeId))).getSingle();

  /// Deletes the store together with its cart and shopping history.
  Future<void> deleteStore(int storeId) {
    return (_database.delete(_database.storeTable)..where((t) => t.id.equals(storeId))).go();
  }

  Future<int> createStore(String storeName) async {
    final newStoreID = await _database
        .into(_database.storeTable)
        .insert(StoreTableCompanion.insert(storeName: storeName, createdAt: DateTime.now()));

    return newStoreID;
  }

  Future<void> setShopping({required int storeId, required bool isShopping}) {
    return (_database.update(_database.storeTable)..where((t) => t.id.equals(storeId)))
        .write(StoreTableCompanion(isShopping: Value(isShopping)));
  }

  /// Ends shopping at the store, returning its list to preparation.
  ///
  /// Checked products leave the cart and are saved to the store's history and as its previous shopping, together
  /// with [amountSpent]. Unchecked ones stay on the list. When nothing is checked, nothing is saved.
  Future<void> finishShopping({required int storeId, double? amountSpent}) {
    return _database.transaction(() async {
      final now = DateTime.now();
      final cart = _database.cartItemTable;
      final products = _database.productTable;
      final bought = await (_database.select(cart).join([innerJoin(products, products.id.equalsExp(cart.productId))])
            ..where(cart.storeId.equals(storeId) & cart.isChecked.equals(true))
            ..orderBy([OrderingTerm.asc(products.name)]))
          .get();

      if (bought.isNotEmpty) {
        final shoppingHistoryId = await _database
            .into(_database.shoppingHistoryTable)
            .insert(ShoppingHistoryTableCompanion.insert(storeId: storeId, date: now, amountSpent: Value(amountSpent)));
        await _database.batch(
          (batch) => batch.insertAll(_database.shoppingHistoryItemTable, [
            for (final row in bought)
              ShoppingHistoryItemTableCompanion.insert(
                shoppingHistoryId: shoppingHistoryId,
                productName: row.readTable(products).name,
                amountType: row.readTable(products).amountType,
                quantity: row.readTable(cart).quantity,
              ),
          ]),
        );
        await (_database.delete(cart)..where((t) => t.storeId.equals(storeId) & t.isChecked.equals(true))).go();
      }

      await (_database.update(_database.storeTable)..where((t) => t.id.equals(storeId))).write(
        bought.isNotEmpty
            ? StoreTableCompanion(
                isShopping: const Value(false),
                previousShoppingDate: Value(now),
                previousShoppingAmountSpent: Value(amountSpent),
                previousShoppingArticlesBought: Value(bought.length),
              )
            : const StoreTableCompanion(isShopping: Value(false)),
      );
    });
  }
}
