import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:spiskalica/feature/product/domain/model/amount_type.dart';
import 'package:spiskalica/feature/product/domain/model/product_model.dart';

abstract class ShoppingEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class ShoppingLoadProductsEvent extends ShoppingEvent;

class ShoppingQueryProductsEvent extends ShoppingEvent {
  new({required this.query});
  final String query;

  @override
  List<Object?> get props => [query];
}

/// Puts the product's default amount on the list, or adds a step of its unit when it's already there.
class ShoppingAddProductEvent extends ShoppingEvent {
  new({required this.productId});
  final int productId;

  @override
  List<Object?> get props => [productId];
}

/// Takes a step of the product's unit off the list, removing it once nothing is left.
class ShoppingDecreaseQuantityEvent extends ShoppingEvent {
  new({required this.productId});
  final int productId;

  @override
  List<Object?> get props => [productId];
}

/// Sets the product's quantity on the list to a typed [quantity].
class ShoppingUpdateQuantityEvent extends ShoppingEvent {
  new({required this.productId, required this.quantity});
  final int productId;
  final double quantity;

  @override
  List<Object?> get props => [productId, quantity];
}

/// Adds the product with [productName] to the list, creating it first if no saved product has that name.
///
/// [amountType], [categoryId] and [quantity] only apply when a new product is created. Without a [quantity], the
/// unit's default amount goes on the list.
class ShoppingSubmitProductEvent extends ShoppingEvent {
  new({required this.productName, this.amountType = AmountType.piece, this.categoryId, this.quantity});
  final String productName;
  final AmountType amountType;
  final int? categoryId;
  final double? quantity;

  @override
  List<Object?> get props => [productName, amountType, categoryId, quantity];
}

/// Saves the edited [product]'s name, unit and category. A new unit resets its quantity on every list to zero.
class ShoppingUpdateProductEvent extends ShoppingEvent {
  new({required this.product});
  final ProductModel product;

  @override
  List<Object?> get props => [product];
}

/// Deletes the product, taking it off every store's list.
class ShoppingDeleteProductEvent extends ShoppingEvent {
  new({required this.productId});
  final int productId;

  @override
  List<Object?> get props => [productId];
}

class ShoppingCreateCategoryEvent extends ShoppingEvent {
  new({required this.title, required this.color});
  final String title;
  final Color color;

  @override
  List<Object?> get props => [title, color];
}

class ShoppingUpdateCategoryEvent extends ShoppingEvent {
  new({required this.categoryId, required this.title, required this.color});
  final int categoryId;
  final String title;
  final Color color;

  @override
  List<Object?> get props => [categoryId, title, color];
}

/// Deletes the category, moving its products to the default one.
class ShoppingDeleteCategoryEvent extends ShoppingEvent {
  new({required this.categoryId});
  final int categoryId;

  @override
  List<Object?> get props => [categoryId];
}

class ShoppingStartShoppingEvent extends ShoppingEvent;

class ShoppingBackToPreparationEvent extends ShoppingEvent;

/// Puts the product in the basket, or takes it back out.
class ShoppingToggleCheckedEvent extends ShoppingEvent {
  new({required this.productId});
  final int productId;

  @override
  List<Object?> get props => [productId];
}

/// Ends shopping, saving checked products with [amountSpent] as this store's previous shopping.
class ShoppingFinishEvent extends ShoppingEvent {
  new({this.amountSpent});
  final double? amountSpent;

  @override
  List<Object?> get props => [amountSpent];
}
