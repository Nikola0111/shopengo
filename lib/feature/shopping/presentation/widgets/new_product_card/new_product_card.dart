import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:spiskalica/core/presentation/style/custom_colors.dart';
import 'package:spiskalica/core/presentation/style/custom_text_styles.dart';
import 'package:spiskalica/feature/category/domain/model/category_model.dart';
import 'package:spiskalica/feature/product/domain/model/amount_type.dart';
import 'package:spiskalica/feature/shopping/presentation/widgets/new_product_card/new_product_card_header.dart';
import 'package:spiskalica/feature/shopping/presentation/widgets/new_product_card/new_product_quantity_field.dart';
import 'package:spiskalica/feature/shopping/presentation/widgets/new_product_card/new_product_save_button.dart';
import 'package:spiskalica/feature/shopping/presentation/widgets/new_product_card/new_product_section_label.dart';
import 'package:spiskalica/feature/shopping/presentation/widgets/new_product_card/product_details_fields.dart';
import 'package:spiskalica/generated/locale_keys.g.dart';

/// Offers to create a product named [name], expanding to pick its unit, category and amount before saving.
class NewProductCard extends StatelessWidget {
  const new({
    required this.name,
    required this.isExpanded,
    required this.onExpandToggled,
    required this.amountType,
    required this.onAmountTypeSelected,
    required this.categories,
    required this.categoryId,
    required this.onCategorySelected,
    required this.onNewCategoryPressed,
    required this.quantityController,
    required this.onSavePressed,
    required this.onCancelPressed,
    super.key,
  });

  final String name;
  final bool isExpanded;
  final VoidCallback onExpandToggled;
  final AmountType amountType;
  final ValueChanged<AmountType> onAmountTypeSelected;
  final List<CategoryModel> categories;
  final int categoryId;
  final ValueChanged<int> onCategorySelected;
  final VoidCallback onNewCategoryPressed;
  final TextEditingController quantityController;
  final VoidCallback onSavePressed;

  /// Leaves creating the product without saving it.
  final VoidCallback onCancelPressed;

  @override
  Widget build(BuildContext context) {
    final colors = CustomColors.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        children: [
          NewProductCardHeader(name: name, isExpanded: isExpanded, onPressed: onExpandToggled),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: isExpanded
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: colors.divider)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 15, 14, 14),
                      child: Column(
                        children: [
                          ProductDetailsFields(
                            amountType: amountType,
                            onAmountTypeSelected: onAmountTypeSelected,
                            categories: categories,
                            categoryId: categoryId,
                            onCategorySelected: onCategorySelected,
                            onNewCategoryPressed: onNewCategoryPressed,
                          ),
                          const SizedBox(height: 14),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: NewProductSectionLabel(text: LocaleKeys.addProductSheet_quantity.tr()),
                          ),
                          const SizedBox(height: 8),
                          NewProductQuantityField(controller: quantityController, amountType: amountType),
                          const SizedBox(height: 14),
                          NewProductSaveButton(onPressed: onSavePressed),
                          const SizedBox(height: 4),
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: TextButton(
                              onPressed: onCancelPressed,
                              style: TextButton.styleFrom(
                                foregroundColor: colors.mutedText,
                                shape: const StadiumBorder(),
                              ),
                              child: Text(
                                LocaleKeys.addProductSheet_cancel.tr(),
                                style: CustomTextStyles.of(context).semiBold15.copyWith(color: colors.mutedText),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
