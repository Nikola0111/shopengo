import 'package:spiskalica/feature/cart/data/datasource/cart_datasource.dart';
import 'package:spiskalica/feature/cart/data/mapper/cart_item_mapper.dart';
import 'package:spiskalica/feature/cart/data/repository/cart_repository.dart';
import 'package:spiskalica/feature/cart/domain/model/cart_item_model.dart';

class CartRepositoryImpl implements CartRepository {
  new(this._cartDatasource, this._cartItemMapper);

  final CartDatasource _cartDatasource;
  final CartItemMapper _cartItemMapper;

  @override
  Future<List<CartItemModel>> getCartItems(int storeId) async {
    final cartData = await _cartDatasource.getCartItems(storeId);
    return _cartItemMapper.toDomainList(cartData);
  }

  @override
  Future<void> addProduct({
    required int storeId,
    required int productId,
    required double quantity,
    required double step,
  }) {
    return _cartDatasource.addProduct(storeId: storeId, productId: productId, quantity: quantity, step: step);
  }

  @override
  Future<void> decreaseQuantity({required int storeId, required int productId, required double step}) {
    return _cartDatasource.decreaseQuantity(storeId: storeId, productId: productId, step: step);
  }

  @override
  Future<void> resetQuantity(int productId) => _cartDatasource.resetQuantity(productId);

  @override
  Future<void> toggleChecked({required int storeId, required int productId}) {
    return _cartDatasource.toggleChecked(storeId: storeId, productId: productId);
  }

  @override
  Future<bool> updateQuantity({required int storeId, required int productId, required double quantity}) {
    return _cartDatasource.updateQuantity(storeId: storeId, productId: productId, quantity: quantity);
  }

  @override
  Future<bool> removeProduct({required int storeId, required int productId}) {
    return _cartDatasource.removeProduct(storeId: storeId, productId: productId);
  }
}
