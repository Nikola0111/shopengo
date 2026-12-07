import 'package:flutter/material.dart';
import 'package:spiskalica/core/presentation/style/custom_colors.dart';
import 'package:spiskalica/core/presentation/style/custom_text_styles.dart';
import 'package:spiskalica/feature/product/domain/model/amount_type.dart';
import 'package:spiskalica/feature/product/presentation/amount_type_extension.dart';
import 'package:spiskalica/feature/shopping/domain/model/shopping_list_item_model.dart';

/// A product on the list. Its quantity can be stepped or typed while preparing, and it can be checked off while
/// shopping.
class ShoppingListItem extends StatelessWidget {
  const new({
    required this.item,
    required this.isShopping,
    required this.onIncreasePressed,
    required this.onDecreasePressed,
    required this.onCheckPressed,
    required this.onQuantityChanged,
    super.key,
  });

  final ShoppingListItemModel item;
  final bool isShopping;
  final VoidCallback onIncreasePressed;
  final VoidCallback onDecreasePressed;
  final VoidCallback onCheckPressed;
  final ValueChanged<double> onQuantityChanged;

  static const Duration _phaseSwitchDuration = Duration(milliseconds: 250);

  /// Height of the quantity stepper, kept while shopping so rows don't change height.
  static const double _trailingHeight = 34;

  @override
  Widget build(BuildContext context) {
    final colors = CustomColors.of(context);
    final textStyles = CustomTextStyles.of(context);
    final isChecked = isShopping && item.isChecked;
    final quantityLabel = item.product.amountType.formatQuantity(item.quantity);
    return Material(
      color: colors.background,
      child: InkWell(
        onTap: isShopping ? onCheckPressed : null,
        splashColor: colors.highlight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
          child: Row(
            children: [
              AnimatedSize(
                duration: _phaseSwitchDuration,
                child: isShopping
                    ? Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: _CheckCircle(isChecked: isChecked),
                      )
                    : const SizedBox.shrink(),
              ),
              Expanded(
                child: Text(
                  item.product.name,
                  style: textStyles.medium16.copyWith(
                    color: isChecked ? colors.mutedText : colors.dark,
                    decoration: isChecked ? TextDecoration.lineThrough : null,
                    decorationColor: colors.mutedText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: _trailingHeight,
                child: AnimatedSwitcher(
                  duration: _phaseSwitchDuration,
                  child: isShopping
                      ? Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              quantityLabel,
                              style: textStyles.semiBold15.copyWith(
                                color: isChecked ? colors.mutedText : colors.quantityText,
                              ),
                            ),
                          ),
                        )
                      : _QuantityStepper(
                          quantity: item.quantity,
                          amountType: item.product.amountType,
                          onIncreasePressed: onIncreasePressed,
                          onDecreasePressed: onDecreasePressed,
                          onQuantityChanged: onQuantityChanged,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckCircle extends StatelessWidget {
  const new({required this.isChecked});

  final bool isChecked;

  static const double _size = 26;

  @override
  Widget build(BuildContext context) {
    final colors = CustomColors.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        color: isChecked ? colors.primary : colors.background,
        shape: BoxShape.circle,
        border: Border.all(color: isChecked ? colors.primary : colors.checkboxBorder, width: 2),
      ),
      child: isChecked ? Icon(Icons.check_rounded, size: 16, color: colors.primaryText) : null,
    );
  }
}

/// − and + change the quantity by the unit's step. Tapping the quantity lets it be typed instead.
class _QuantityStepper extends StatefulWidget {
  const new({
    required this.quantity,
    required this.amountType,
    required this.onIncreasePressed,
    required this.onDecreasePressed,
    required this.onQuantityChanged,
  });

  final double quantity;
  final AmountType amountType;
  final VoidCallback onIncreasePressed;
  final VoidCallback onDecreasePressed;
  final ValueChanged<double> onQuantityChanged;

  /// Shared by the quantity label and field so switching between them doesn't shift the text.
  static TextStyle textStyle(BuildContext context) =>
      CustomTextStyles.of(context).semiBold14.copyWith(color: CustomColors.of(context).dark);

  @override
  State<_QuantityStepper> createState() => _QuantityStepperState();
}

class _QuantityStepperState extends State<_QuantityStepper> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        _onEditingDone();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onLabelPressed() {
    _controller.text = AmountTypeExtension.editableQuantity(widget.quantity);
    _controller.selection = TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
    setState(() => _isEditing = true);
    _focusNode.requestFocus();
  }

  /// Saves a valid typed quantity. An empty or zero one keeps the old quantity, since − is how a product is removed.
  void _onEditingDone() {
    if (!_isEditing) {
      return;
    }

    final quantity = AmountTypeExtension.parseQuantity(_controller.text);
    if (quantity != null && quantity != widget.quantity) {
      widget.onQuantityChanged(quantity);
    }
    setState(() => _isEditing = false);
  }

  @override
  Widget build(BuildContext context) {
    final quantity = _isEditing
        ? _QuantityField(controller: _controller, focusNode: _focusNode, amountType: widget.amountType)
        : _QuantityLabel(quantity: widget.quantity, amountType: widget.amountType, onPressed: _onLabelPressed);
    return Material(
      color: CustomColors.of(context).fill,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(symbol: '−', onPressed: widget.onDecreasePressed),
          quantity,
          _StepperButton(symbol: '+', onPressed: widget.onIncreasePressed),
        ],
      ),
    );
  }
}

/// The stepper's quantity with its unit, e.g. 1.5 kg.
class _QuantityLabel extends StatelessWidget {
  const new({required this.quantity, required this.amountType, required this.onPressed});

  final double quantity;
  final AmountType amountType;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.opaque,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 34),
        child: Center(
          widthFactor: 1,
          child: Text(
            amountType.formatQuantity(quantity),
            textAlign: TextAlign.center,
            style: _QuantityStepper.textStyle(context),
          ),
        ),
      ),
    );
  }
}

/// The stepper's quantity being typed, with its unit after it.
class _QuantityField extends StatelessWidget {
  const new({required this.controller, required this.focusNode, required this.amountType});

  final TextEditingController controller;
  final FocusNode focusNode;
  final AmountType amountType;

  @override
  Widget build(BuildContext context) {
    final textStyle = _QuantityStepper.textStyle(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 44,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: amountType.quantityKeyboardType,
            inputFormatters: amountType.quantityInputFormatters,
            textInputAction: TextInputAction.done,
            textAlign: TextAlign.end,
            style: textStyle,
            cursorColor: CustomColors.of(context).primary,
            // The number pad has no done key, so tapping anywhere else saves.
            onTapOutside: (_) => focusNode.unfocus(),
            onSubmitted: (_) => focusNode.unfocus(),
            decoration: const InputDecoration(isCollapsed: true, border: InputBorder.none),
          ),
        ),
        Text(' ${amountType.shortLabel}', style: textStyle),
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const new({required this.symbol, required this.onPressed});

  final String symbol;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = CustomColors.of(context);
    return InkWell(
      onTap: onPressed,
      splashColor: colors.highlight,
      child: SizedBox.square(
        dimension: 34,
        child: Center(
          child: Text(symbol, style: CustomTextStyles.of(context).regular18.copyWith(color: colors.primary, height: 1)),
        ),
      ),
    );
  }
}
