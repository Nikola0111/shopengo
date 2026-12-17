import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:spiskalica/core/presentation/style/custom_colors.dart';
import 'package:spiskalica/core/presentation/style/custom_text_styles.dart';
import 'package:spiskalica/core/presentation/widgets/app_bottom_sheet.dart';
import 'package:spiskalica/core/presentation/widgets/grouped_card.dart';
import 'package:spiskalica/core/presentation/widgets/section_label.dart';
import 'package:spiskalica/core/presentation/widgets/sheet_drag_handle.dart';
import 'package:spiskalica/core/presentation/widgets/sheet_header.dart';
import 'package:spiskalica/feature/category/domain/model/category_model.dart';
import 'package:spiskalica/feature/category/presentation/category_model_extension.dart';
import 'package:spiskalica/feature/home/domain/model/store_model.dart';
import 'package:spiskalica/feature/product/domain/model/amount_type.dart';
import 'package:spiskalica/feature/product/presentation/amount_type_extension.dart';
import 'package:spiskalica/feature/shopping/domain/cubit/shopping_bloc.dart';
import 'package:spiskalica/feature/shopping/domain/cubit/shopping_event.dart';
import 'package:spiskalica/feature/shopping/domain/cubit/shopping_state.dart';
import 'package:spiskalica/feature/shopping/presentation/widgets/categories_sheet.dart';
import 'package:spiskalica/feature/shopping/presentation/widgets/edit_product_sheet.dart';
import 'package:spiskalica/feature/shopping/presentation/widgets/new_product_card/new_category_chip.dart';
import 'package:spiskalica/feature/shopping/presentation/widgets/new_product_card/new_product_card.dart';
import 'package:spiskalica/feature/shopping/presentation/widgets/product_name_field.dart';
import 'package:spiskalica/generated/locale_keys.g.dart';

class AddProductSheet extends StatefulWidget {
  const new({required this.store, super.key});

  final StoreModel store;

  static Future<void> show(BuildContext context, {required StoreModel store}) async {
    final bloc = context.read<ShoppingBloc>();
    await AppBottomSheet.show<void>(
      context,
      builder: (context) => BlocProvider.value(
        value: bloc,
        child: AddProductSheet(store: store),
      ),
    );
    bloc.add(ShoppingQueryProductsEvent(query: ''));
  }

  @override
  State<AddProductSheet> createState() => _AddProductSheetState();
}

class _AddProductSheetState extends State<AddProductSheet> {
  /// Trimmed query length from which the new product card opens by itself, unless saved products match it.
  static const int _expandedQueryLength = 3;

  final _controller = TextEditingController();
  final _quantityController = TextEditingController(text: _defaultQuantityText(AmountType.piece));
  bool _isNewProductExpanded = false;
  AmountType _amountType = AmountType.piece;
  int _categoryId = CategoryModel.defaultCategoryId;

  @override
  void dispose() {
    _controller.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  static String _defaultQuantityText(AmountType amountType) =>
      AmountTypeExtension.editableQuantity(amountType.defaultQuantity);

  /// A different unit has a different sensible amount, e.g. 500 g but 1 kg.
  void _onAmountTypeSelected(AmountType amountType) {
    if (amountType == _amountType) {
      return;
    }
    _quantityController.text = _defaultQuantityText(amountType);
    setState(() => _amountType = amountType);
  }

  /// Opens the new product card only when nothing saved matches, so matching products stay in view above the keyboard.
  static bool _shouldAutoExpand(ShoppingState state) =>
      state.query.trim().length >= _expandedQueryLength && state.filteredProducts.isEmpty;

  void _onQueryChanged(String query) => context.read<ShoppingBloc>().add(ShoppingQueryProductsEvent(query: query));

  void _onSubmit(String productName) {
    final bloc = context.read<ShoppingBloc>();
    bloc.add(
      ShoppingSubmitProductEvent(
        productName: productName,
        amountType: _amountType,
        categoryId: bloc.state.existingCategoryId(_categoryId),
        quantity: AmountTypeExtension.parseQuantity(_quantityController.text),
      ),
    );
    _resetNewProduct();
  }

  /// Clears the field and the query together, so the sheet goes back to the product list.
  ///
  /// The sheet clears the query, not the submit, so a query typed while a submit is still saving stays.
  void _resetNewProduct() {
    _controller.clear();
    context.read<ShoppingBloc>().add(ShoppingQueryProductsEvent(query: ''));
    _quantityController.text = _defaultQuantityText(AmountType.piece);
    setState(() {
      _isNewProductExpanded = false;
      _amountType = AmountType.piece;
      _categoryId = CategoryModel.defaultCategoryId;
    });
  }

  Future<void> _onNewCategoryPressed() async {
    final categoryId = await NewCategoryChip.createCategory(context);
    if (categoryId != null && mounted) {
      setState(() => _categoryId = categoryId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    // `useSafeArea` already keeps the sheet below the status bar, so size it from the space it's given.
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height: constraints.maxHeight - AppBottomSheet.fullHeightTopGap,
        child: Column(
          children: [
            const SheetDragHandle(),
            SheetHeader(
              title: LocaleKeys.addProductSheet_addTo.tr(namedArgs: {'storeName': widget.store.storeName}),
              buttonText: LocaleKeys.addProductSheet_done.tr(),
              onButtonPressed: () => context.pop(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: ProductNameField(
                controller: _controller,
                onChanged: _onQueryChanged,
                onSubmitted: _onSubmit,
                // Keeps the keyboard open so several products can be added in a row.
                onEditingComplete: () {},
              ),
            ),
            Expanded(
              child: BlocConsumer<ShoppingBloc, ShoppingState>(
                // Only a flip of the auto-expand rule changes the expansion, so a manual toggle sticks while typing.
                listenWhen: (previous, current) => _shouldAutoExpand(previous) != _shouldAutoExpand(current),
                listener: (context, state) => setState(() => _isNewProductExpanded = _shouldAutoExpand(state)),
                builder: (context, state) {
                  final products = state.filteredProducts;
                  return ListView(
                    padding: EdgeInsets.fromLTRB(20, 4, 20, 30 + bottomInset),
                    children: [
                      if (state.isNewProductQuery) ...[
                        NewProductCard(
                          name: state.query.trim(),
                          isExpanded: _isNewProductExpanded,
                          onExpandToggled: () => setState(() => _isNewProductExpanded = !_isNewProductExpanded),
                          amountType: _amountType,
                          onAmountTypeSelected: _onAmountTypeSelected,
                          categories: state.categories,
                          categoryId: state.existingCategoryId(_categoryId),
                          onCategorySelected: (categoryId) => setState(() => _categoryId = categoryId),
                          onNewCategoryPressed: _onNewCategoryPressed,
                          quantityController: _quantityController,
                          onSavePressed: () => _onSubmit(state.query),
                          onCancelPressed: _resetNewProduct,
                        ),
                        const SizedBox(height: 18),
                      ],
                      if (products.isNotEmpty) ...[
                        SectionLabel(
                          title: LocaleKeys.addProductSheet_frequentlyBought.tr(),
                          dotColor: CustomColors.of(context).primary,
                        ),
                        const SizedBox(height: 8),
                        GroupedCard(
                          children: [
                            for (final product in products)
                              _ProductRow(
                                name: product.name,
                                subtitle:
                                    state.categories
                                        .where((e) => e.id == product.categoryId)
                                        .firstOrNull
                                        ?.displayTitle ??
                                    '',
                                quantityInList: switch (state.cartQuantities[product.id]) {
                                  final quantity? => product.amountType.formatQuantity(quantity),
                                  null => null,
                                },
                                onEditPressed: () => EditProductSheet.show(context, product: product),
                                onAddPressed: () =>
                                    context.read<ShoppingBloc>().add(ShoppingAddProductEvent(productId: product.id)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                      Center(
                        child: TextButton(
                          onPressed: () => CategoriesSheet.show(context),
                          style: TextButton.styleFrom(foregroundColor: CustomColors.of(context).accentText),
                          child: Text(
                            LocaleKeys.addProductSheet_manageCategories.tr(),
                            style: CustomTextStyles.of(context).semiBold16
                                .copyWith(color: CustomColors.of(context).accentText),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const new({
    required this.name,
    required this.subtitle,
    required this.onEditPressed,
    required this.onAddPressed,
    this.quantityInList,
  });

  final String name;
  final String subtitle;

  /// The quantity on the list with its unit, e.g. 1,5 kg, or null when the product isn't on it.
  final String? quantityInList;
  final VoidCallback onEditPressed;
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final colors = CustomColors.of(context);
    final textStyles = CustomTextStyles.of(context);
    final quantity = quantityInList;
    return ColoredBox(
      color: colors.background,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: textStyles.medium15.copyWith(color: colors.dark),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: textStyles.regular12.copyWith(color: colors.mutedText),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: onEditPressed,
              icon: const Icon(Icons.edit_outlined),
              iconSize: 20,
              color: colors.mutedText,
              visualDensity: VisualDensity.compact,
            ),
            if (quantity != null) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: colors.highlight, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  LocaleKeys.addProductSheet_inList.tr(namedArgs: {'quantity': quantity}),
                  style: textStyles.semiBold12.copyWith(color: colors.accentText),
                ),
              ),
            ],
            const SizedBox(width: 12),
            Material(
              color: colors.background,
              shape: CircleBorder(side: BorderSide(color: colors.outline)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onAddPressed,
                splashColor: colors.highlight,
                highlightColor: colors.surface,
                child: SizedBox.square(
                  dimension: 30,
                  child: Center(
                    child: Text('+', style: textStyles.regular18.copyWith(color: colors.primary, height: 1)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
