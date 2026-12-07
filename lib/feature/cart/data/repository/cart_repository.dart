import 'package:spiskalica/feature/cart/domain/model/cart_item_model.dart';

abstract class CartRepository {
  Future<List<CartItemModel>> getCartItems(int storeId);
  Future<void> addProduct({
    required int storeId,
    required int productId,
    required double quantity,
    required double step,
  });
  Future<void> decreaseQuantity({required int storeId, required int productId, required double step});
  Future<void> resetQuantity(int productId);
  Future<void> toggleChecked({required int storeId, required int productId});
  Future<bool> updateQuantity({required int storeId, required int productId, required double quantity});
  Future<bool> removeProduct({required int storeId, required int productId});
}
