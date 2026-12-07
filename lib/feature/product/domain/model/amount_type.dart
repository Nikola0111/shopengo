/// The unit a product is bought in.
///
/// [step] is how much the list's + and − change the quantity, and [defaultQuantity] is how much goes on the list
/// when the product is added without an amount.
enum AmountType {
  piece(step: 1, defaultQuantity: 1, allowsDecimals: false),
  pack(step: 1, defaultQuantity: 1, allowsDecimals: false),
  gram(step: 50, defaultQuantity: 500, allowsDecimals: false),
  kilogram(step: 0.5, defaultQuantity: 1, allowsDecimals: true),
  liter(step: 0.5, defaultQuantity: 1, allowsDecimals: true);

  new({required this.step, required this.defaultQuantity, required this.allowsDecimals});

  final double step;

  final double defaultQuantity;

  /// Whether a quantity can be typed with decimals, e.g. 1,5 kg but not 1,5 pcs.
  final bool allowsDecimals;
}
