import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:spiskalica/core/presentation/utils/amount_formatter.dart';
import 'package:spiskalica/feature/product/domain/model/amount_type.dart';
import 'package:spiskalica/generated/locale_keys.g.dart';

extension AmountTypeExtension on AmountType {
  String get shortLabel => switch (this) {
    AmountType.piece => LocaleKeys.amountType_piece.tr(),
    AmountType.pack => LocaleKeys.amountType_pack.tr(),
    AmountType.gram => LocaleKeys.amountType_gram.tr(),
    AmountType.kilogram => LocaleKeys.amountType_kilogram.tr(),
    AmountType.liter => LocaleKeys.amountType_liter.tr(),
  };

  /// [quantity] with this unit, e.g. 1,5 kg.
  String formatQuantity(double quantity) => '${AmountFormatter.format(quantity)} $shortLabel';

  /// Keyboard for typing a quantity in this unit.
  TextInputType get quantityKeyboardType => TextInputType.numberWithOptions(decimal: allowsDecimals);

  /// Lets through only what [parseQuantity] understands: digits, and for decimal units one separator and two
  /// decimals.
  List<TextInputFormatter> get quantityInputFormatters => [
    FilteringTextInputFormatter.allow(allowsDecimals ? RegExp(r'^\d{0,5}([.,]\d{0,2})?') : RegExp(r'^\d{0,5}')),
  ];

  /// The quantity typed as [text], accepting a comma or a dot, or null when it's empty or not above zero.
  static double? parseQuantity(String text) {
    final quantity = double.tryParse(text.trim().replaceAll(',', '.'));
    return quantity != null && quantity > 0 ? quantity : null;
  }

  /// [quantity] as it's prefilled in a field, e.g. 1,5 in Serbian, without thousands grouping.
  static String editableQuantity(double quantity) => NumberFormat('0.##').format(quantity);
}
