import 'package:flutter/material.dart';
import 'package:spiskalica/core/presentation/style/custom_colors.dart';
import 'package:spiskalica/core/presentation/style/custom_text_styles.dart';
import 'package:spiskalica/feature/product/domain/model/amount_type.dart';
import 'package:spiskalica/feature/product/presentation/amount_type_extension.dart';

/// How much of a new product goes on the list, typed in its [amountType].
class NewProductQuantityField extends StatelessWidget {
  const new({required this.controller, required this.amountType, super.key});

  final TextEditingController controller;
  final AmountType amountType;

  @override
  Widget build(BuildContext context) {
    final colors = CustomColors.of(context);
    final textStyle = CustomTextStyles.of(context).regular17;
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: amountType.quantityKeyboardType,
              inputFormatters: amountType.quantityInputFormatters,
              style: textStyle.copyWith(color: colors.dark),
              cursorColor: colors.primary,
              // The number pad has no done key.
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              decoration: const InputDecoration(isCollapsed: true, border: InputBorder.none),
            ),
          ),
          const SizedBox(width: 8),
          Text(amountType.shortLabel, style: textStyle.copyWith(color: colors.mutedText)),
        ],
      ),
    );
  }
}
