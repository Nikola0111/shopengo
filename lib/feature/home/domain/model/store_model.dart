import 'package:freezed_annotation/freezed_annotation.dart';

part '../../../../generated/feature/home/domain/model/store_model.freezed.dart';

@freezed
class StoreModel with _$StoreModel {
  new({
    required this.id,
    required this.storeName,
    this.currency,
    this.previousShoppingAmountSpent,
    this.previousShoppingArticlesBought,
    this.previousShoppingDate,
    this.isShopping = false,
    this.cartProductCount = 0,
  });

  /// Shown for amounts while stores don't have a currency set.
  static const defaultCurrency = 'RSD';

  final int id;

  final String storeName;

  final String? currency;

  final DateTime? previousShoppingDate;

  final double? previousShoppingAmountSpent;

  final int? previousShoppingArticlesBought;

  /// Whether the store's list is being shopped, as opposed to prepared.
  final bool isShopping;

  /// How many products are on the store's list.
  final int cartProductCount;

  String get displayCurrency => currency ?? defaultCurrency;
}
