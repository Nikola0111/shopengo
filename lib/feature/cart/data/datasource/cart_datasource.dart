import 'package:drift/drift.dart';
import 'package:spiskalica/core/presentation/utils/app_database.dart';

class CartDatasource {
  const new(this._database);
  final AppDatabase _database;

  Future<List<CartItemTableData>> getCartItems(int storeId) =>
      (_database.select(_database.cartItemTable)..where((t) => t.storeId.equals(storeId))).get();

  /// Puts [quantity] of the product on the store's list, or adds [step] to it when it's already there.
  ///
  /// Runs in a transaction so that quick successive calls each add a step.
  Future<void> addProduct({
    required int storeId,
    required int productId,
    required double quantity,
    required double step,
  }) {
    return _database.transaction(() async {
      final current = await _getQuantity(storeId: storeId, productId: productId);
      if (current == null) {
        await _database
            .into(_database.cartItemTable)
            .insert(CartItemTableCompanion.insert(storeId: storeId, productId: productId, quantity: quantity));
        return;
      }
      await _writeQuantity(storeId: storeId, productId: productId, quantity: _rounded(current + step));
    });
  }

  /// Takes [step] of the product off the store's list, deleting the item when nothing would be left.
  ///
  /// Runs in a transaction so that quick successive calls each take a step off.
  Future<void> decreaseQuantity({required int storeId, required int productId, required double step}) {
    return _database.transaction(() async {
      final current = await _getQuantity(storeId: storeId, productId: productId);
      if (current == null) {
        return;
      }
      final quantity = _rounded(current - step);
      if (quantity > 0) {
        await _writeQuantity(storeId: storeId, productId: productId, quantity: quantity);
      } else {
        await removeProduct(storeId: storeId, productId: productId);
      }
    });
  }

  /// Sets the product's quantity to zero on every store's list, since it meant something else in its old unit.
  Future<void> resetQuantity(int productId) {
    return (_database.update(
      _database.cartItemTable,
    )..where((t) => t.productId.equals(productId))).write(const CartItemTableCompanion(quantity: Value(0)));
  }

  /// Puts the product in the basket, or takes it back out.
  ///
  /// Flips the stored value, so that quick successive calls each take effect.
  Future<void> toggleChecked({required int storeId, required int productId}) {
    return (_database.update(_database.cartItemTable)
          ..where((t) => t.storeId.equals(storeId) & t.productId.equals(productId)))
        .write(CartItemTableCompanion.custom(isChecked: _database.cartItemTable.isChecked.not()));
  }

  Future<bool> updateQuantity({required int storeId, required int productId, required double quantity}) async {
    final updatedRows = await _writeQuantity(storeId: storeId, productId: productId, quantity: _rounded(quantity));
    return updatedRows > 0;
  }

  Future<bool> removeProduct({required int storeId, required int productId}) async {
    final deletedRows = await (_database.delete(
      _database.cartItemTable,
    )..where((t) => t.storeId.equals(storeId) & t.productId.equals(productId))).go();

    return deletedRows > 0;
  }

  Future<double?> _getQuantity({required int storeId, required int productId}) async {
    final item = await (_database.select(
      _database.cartItemTable,
    )..where((t) => t.storeId.equals(storeId) & t.productId.equals(productId))).getSingleOrNull();
    return item?.quantity;
  }

  Future<int> _writeQuantity({required int storeId, required int productId, required double quantity}) {
    return (_database.update(_database.cartItemTable)
          ..where((t) => t.storeId.equals(storeId) & t.productId.equals(productId)))
        .write(CartItemTableCompanion(quantity: Value(quantity)));
  }

  /// Rounds to two decimals, so adding steps to a typed amount doesn't drift, e.g. 0,3 + 0,5 stays 0,8.
  static double _rounded(double quantity) => (quantity * 100).roundToDouble() / 100;
}
