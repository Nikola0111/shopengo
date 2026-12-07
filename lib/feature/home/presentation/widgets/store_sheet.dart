import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spiskalica/core/presentation/style/custom_colors.dart';
import 'package:spiskalica/core/presentation/style/custom_text_styles.dart';
import 'package:spiskalica/core/presentation/widgets/app_bottom_sheet.dart';
import 'package:spiskalica/core/presentation/widgets/sheet_drag_handle.dart';
import 'package:spiskalica/core/presentation/widgets/sheet_header.dart';
import 'package:spiskalica/feature/home/domain/model/store_model.dart';
import 'package:spiskalica/generated/locale_keys.g.dart';

/// Actions for a store: for now, deleting it.
class StoreSheet extends StatelessWidget {
  const new({required this.store, super.key});

  final StoreModel store;

  /// Returns true when the store should be deleted.
  static Future<bool> show(BuildContext context, {required StoreModel store}) async {
    final shouldDelete = await AppBottomSheet.show<bool>(context, builder: (context) => StoreSheet(store: store));
    return shouldDelete ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = CustomColors.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetDragHandle(),
          SheetHeader(
            title: store.storeName,
            buttonText: LocaleKeys.storeSheet_done.tr(),
            onButtonPressed: () => context.pop(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LocaleKeys.storeSheet_deleteDescription.tr(),
                  style: CustomTextStyles.of(context).regular14.copyWith(color: colors.hintText),
                ),
                const SizedBox(height: 14),
                _DeleteButton(onPressed: () => context.pop<bool>(true)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeleteButton extends StatelessWidget {
  const new({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = CustomColors.of(context);
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: colors.background,
          foregroundColor: colors.danger,
          shape: StadiumBorder(side: BorderSide(color: colors.danger.withValues(alpha: 0.3))),
        ),
        child: Text(
          LocaleKeys.storeSheet_delete.tr(),
          style: CustomTextStyles.of(context).semiBold16.copyWith(color: colors.danger),
        ),
      ),
    );
  }
}
