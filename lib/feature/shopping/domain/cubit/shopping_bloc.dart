import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spiskalica/feature/cart/data/repository/cart_repository.dart';
import 'package:spiskalica/feature/category/data/repository/category_repository.dart';
import 'package:spiskalica/feature/category/domain/model/category_model.dart';
import 'package:spiskalica/feature/home/data/repository/store_repository.dart';
import 'package:spiskalica/feature/product/data/repository/product_repository.dart';
import 'package:spiskalica/feature/product/domain/model/amount_type.dart';
import 'package:spiskalica/feature/shopping/domain/cubit/shopping_event.dart';
import 'package:spiskalica/feature/shopping/domain/cubit/shopping_state.dart';

class ShoppingBloc extends Bloc<ShoppingEvent, ShoppingState> {
  new(
    this._productRepository,
    this._cartRepository,
    this._categoryRepository,
    this._storeRepository, {
    required this.storeId,
    bool isShopping = false,
    double? previousShoppingAmountSpent,
  }) : super(ShoppingState(isShopping: isShopping, previousShoppingAmountSpent: previousShoppingAmountSpent)) {
    _setupEventListeners();
  }

  final ProductRepository _productRepository;
  final CartRepository _cartRepository;
  final CategoryRepository _categoryRepository;
  final StoreRepository _storeRepository;
  final int storeId;

  void _setupEventListeners() {
    on<ShoppingLoadProductsEvent>((event, emit) async {
      final products = await _productRepository.getAllProducts();
      final categories = await _categoryRepository.getAllCategories();
      final store = await _storeRepository.getStore(storeId);
      emit(
        await _withReloadedCart(
          state.copyWith(
            products: products,
            categories: categories,
            isShopping: store.isShopping,
            previousShoppingAmountSpent: store.previousShoppingAmountSpent,
          ),
        ),
      );
    });

    on<ShoppingQueryProductsEvent>((event, emit) {
      emit(state.copyWith(query: event.query));
    });

    on<ShoppingAddProductEvent>((event, emit) async {
      final amountType = state.amountTypeOf(event.productId);
      if (amountType == null) {
        return;
      }

      await _addToCart(productId: event.productId, amountType: amountType);
      emit(await _withReloadedCart(state));
    });

    on<ShoppingDecreaseQuantityEvent>((event, emit) async {
      final amountType = state.amountTypeOf(event.productId);
      if (amountType == null) {
        return;
      }

      await _cartRepository.decreaseQuantity(storeId: storeId, productId: event.productId, step: amountType.step);
      emit(await _withReloadedCart(state));
    });

    on<ShoppingUpdateQuantityEvent>((event, emit) async {
      if (event.quantity <= 0) {
        return;
      }

      await _cartRepository.updateQuantity(storeId: storeId, productId: event.productId, quantity: event.quantity);
      emit(await _withReloadedCart(state));
    });

    on<ShoppingSubmitProductEvent>((event, emit) async {
      final productName = event.productName.trim();
      if (productName.isEmpty) {
        return;
      }

      final existingProduct = state.products
          .where((e) => e.name.toUpperCase() == productName.toUpperCase())
          .firstOrNull;
      if (existingProduct != null) {
        await _addToCart(productId: existingProduct.id, amountType: existingProduct.amountType);
        emit(await _withReloadedCart(state.copyWith(query: '')));
        return;
      }

      final productId = await _productRepository.createProduct(
        name: productName,
        amountType: event.amountType,
        categoryId: event.categoryId,
      );
      final quantity = event.quantity;
      await _addToCart(
        productId: productId,
        amountType: event.amountType,
        quantity: quantity != null && quantity > 0 ? quantity : null,
      );

      // A new product changes its category's product count.
      emit(
        await _withReloadedCart(
          state.copyWith(
            products: await _productRepository.getAllProducts(),
            categories: await _categoryRepository.getAllCategories(),
            query: '',
          ),
        ),
      );
    });

    on<ShoppingUpdateProductEvent>((event, emit) async {
      final product = event.product.copyWith(name: event.product.name.trim());
      if (!state.isAvailableProductName(product.name, productId: product.id)) {
        return;
      }

      await _productRepository.updateProduct(product);
      final isUnitChanged = state.amountTypeOf(product.id) != product.amountType;
      if (isUnitChanged) {
        await _cartRepository.resetQuantity(product.id);
      }
      // The category may have changed, which changes product counts.
      final updated = state.copyWith(
        products: await _productRepository.getAllProducts(),
        categories: await _categoryRepository.getAllCategories(),
      );
      emit(isUnitChanged ? await _withReloadedCart(updated) : updated);
    });

    on<ShoppingDeleteProductEvent>((event, emit) async {
      await _productRepository.deleteProduct(event.productId);
      emit(
        await _withReloadedCart(
          state.copyWith(
            products: await _productRepository.getAllProducts(),
            categories: await _categoryRepository.getAllCategories(),
          ),
        ),
      );
    });

    on<ShoppingCreateCategoryEvent>((event, emit) async {
      final title = event.title.trim();
      if (title.isEmpty) {
        return;
      }

      await _categoryRepository.createCategory(title: title, color: event.color);
      emit(state.copyWith(categories: await _categoryRepository.getAllCategories()));
    });

    on<ShoppingUpdateCategoryEvent>((event, emit) async {
      final title = event.title.trim();
      // The default category can't be changed.
      if (title.isEmpty || event.categoryId == CategoryModel.defaultCategoryId) {
        return;
      }

      await _categoryRepository.updateCategory(id: event.categoryId, title: title, color: event.color);
      emit(state.copyWith(categories: await _categoryRepository.getAllCategories()));
    });

    on<ShoppingDeleteCategoryEvent>((event, emit) async {
      if (event.categoryId == CategoryModel.defaultCategoryId) {
        return;
      }

      await _categoryRepository.deleteCategory(event.categoryId);
      // Its products moved to the default category.
      emit(
        state.copyWith(
          products: await _productRepository.getAllProducts(),
          categories: await _categoryRepository.getAllCategories(),
        ),
      );
    });

    on<ShoppingStartShoppingEvent>((event, emit) async {
      await _storeRepository.setShopping(storeId: storeId, isShopping: true);
      emit(state.copyWith(isShopping: true));
    });

    on<ShoppingBackToPreparationEvent>((event, emit) async {
      await _storeRepository.setShopping(storeId: storeId, isShopping: false);
      emit(state.copyWith(isShopping: false));
    });

    on<ShoppingToggleCheckedEvent>((event, emit) async {
      await _cartRepository.toggleChecked(storeId: storeId, productId: event.productId);
      emit(await _withReloadedCart(state));
    });

    on<ShoppingFinishEvent>((event, emit) async {
      await _storeRepository.finishShopping(storeId: storeId, amountSpent: event.amountSpent);
      // Finishing with checked products makes this the previous shopping.
      final store = await _storeRepository.getStore(storeId);
      emit(
        await _withReloadedCart(
          state.copyWith(isShopping: false, previousShoppingAmountSpent: store.previousShoppingAmountSpent),
        ),
      );
    });
  }

  /// Puts [quantity], or the unit's default amount, on the list, or adds a step when the product is already there.
  Future<void> _addToCart({required int productId, required AmountType amountType, double? quantity}) {
    return _cartRepository.addProduct(
      storeId: storeId,
      productId: productId,
      quantity: quantity ?? amountType.defaultQuantity,
      step: amountType.step,
    );
  }

  /// Copies [state] with this store's cart reloaded.
  Future<ShoppingState> _withReloadedCart(ShoppingState state) async {
    final cartItems = await _cartRepository.getCartItems(storeId);
    return state.copyWith(
      cartQuantities: {for (final item in cartItems) item.productId: item.quantity},
      checkedProductIds: {
        for (final item in cartItems)
          if (item.isChecked) item.productId,
      },
    );
  }
}
