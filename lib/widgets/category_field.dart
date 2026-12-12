import 'package:flutter/material.dart';
import 'package:whats_in_store_app/utils/options.dart';

/// A product category: pick a suggestion or type your own.
class CategoryField extends StatefulWidget {
  final TextEditingController controller;
  final bool enabled;

  const CategoryField({
    required this.controller,
    this.enabled = true,
    super.key,
  });

  @override
  State<CategoryField> createState() => _CategoryFieldState();
}

class _CategoryFieldState extends State<CategoryField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RawAutocomplete<String>(
    textEditingController: widget.controller,
    focusNode: _focus,
    optionsBuilder: (value) {
      final typed = value.text.trim().toLowerCase();
      return suggestedCategories.where(
        (c) => typed.isEmpty || c.toLowerCase().contains(typed),
      );
    },
    fieldViewBuilder:
        (context, controller, focusNode, onSubmit) => TextFormField(
          key: const ValueKey('category'),
          controller: controller,
          focusNode: focusNode,
          enabled: widget.enabled,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Category',
            hintText: 'e.g. Bakery, Toys, Hardware',
            counterText: '',
          ),
          onFieldSubmitted: (_) => onSubmit(),
        ),
    optionsViewBuilder:
        (context, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240, maxWidth: 320),
              child: ListView(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                children: [
                  for (final option in options)
                    ListTile(
                      dense: true,
                      title: Text(option),
                      onTap: () => onSelected(option),
                    ),
                ],
              ),
            ),
          ),
        ),
  );
}
