import 'package:flutter/material.dart';
import 'package:spiskalica/core/presentation/style/custom_colors.dart';
import 'package:spiskalica/core/presentation/style/custom_text_styles.dart';

class HomeTextField extends StatelessWidget {
  const new({
    required this.isVisible,
    required this.onDone,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    super.key,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isVisible;
  final VoidCallback onDone;
  final ValueChanged<String?> onChanged;

  static const _duration = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      height: isVisible ? 48 : 0,
      duration: _duration,
      curve: Curves.easeIn,
      // The collapsed field stays in the tree, so keep it out of focus: otherwise the route's
      // focus scope restores it (and the keyboard) when a pushed route is popped.
      child: ExcludeFocus(
        excluding: !isVisible,
        child: TextFormField(
          controller: controller,
          focusNode: focusNode,
          onChanged: onChanged,
          style: CustomTextStyles.of(context).regular18
              .copyWith(height: 1.01, color: CustomColors.of(context).secondaryText),
          onFieldSubmitted: (_) => onDone(),
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            fillColor: CustomColors.of(context).background,
            filled: true,
          ),
        ),
      ),
    );
  }
}
