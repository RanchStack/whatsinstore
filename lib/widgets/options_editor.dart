import 'package:flutter/material.dart';
import 'package:whats_in_store_app/utils/options.dart';
import 'package:whats_in_store_app/utils/text.dart';

class _OptionRow {
  final TextEditingController key;
  final TextEditingController value;
  final bool fixed;

  _OptionRow(String key, String value, {required this.fixed})
    : key = TextEditingController(text: fixed ? key : optionKeyLabel(key)),
      value = TextEditingController(text: value);

  void dispose() {
    key.dispose();
    value.dispose();
  }
}

/// Holds the option rows for an [OptionsEditor]: size, color and flavor always,
/// plus any other labels (scent, style, count…).
class OptionsController extends ChangeNotifier {
  OptionsController([Map<String, String> initial = const {}]) {
    for (final key in const ['size', 'color', 'flavor']) {
      _rows.add(_OptionRow(key, initial[key] ?? '', fixed: true));
    }
    for (final e in orderedOptions(initial)) {
      if (!const ['size', 'color', 'flavor'].contains(e.key)) {
        _rows.add(_OptionRow(e.key, e.value, fixed: false));
      }
    }
  }

  final List<_OptionRow> _rows = [];

  void addRow() {
    _rows.add(_OptionRow('', '', fixed: false));
    notifyListeners();
  }

  void removeRow(int index) {
    _rows.removeAt(index).dispose();
    notifyListeners();
  }

  /// The filled-in options, with normalized labels.
  Map<String, String> get options => {
    for (final row in _rows)
      if (cleanText(row.value.text).isNotEmpty &&
          isValidOptionKey(normalizeOptionKey(row.key.text)))
        normalizeOptionKey(row.key.text): cleanText(row.value.text),
  };

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }
}

/// Text fields for a variant's options.
class OptionsEditor extends StatelessWidget {
  final OptionsController controller;
  final bool enabled;

  const OptionsEditor({
    required this.controller,
    this.enabled = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final rows = controller._rows;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < rows.length; i++)
              rows[i].fixed
                  ? TextFormField(
                    key: ValueKey('option-${rows[i].key.text}'),
                    controller: rows[i].value,
                    enabled: enabled,
                    maxLength: 60,
                    decoration: InputDecoration(
                      labelText: optionKeyLabel(rows[i].key.text),
                      counterText: '',
                    ),
                  )
                  : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: rows[i].key,
                          enabled: enabled,
                          decoration: const InputDecoration(
                            labelText: 'Option',
                            hintText: 'scent, style, count…',
                          ),
                          validator: (label) {
                            if (cleanText(rows[i].value.text).isEmpty) {
                              return null;
                            }
                            final key = normalizeOptionKey(label ?? '');
                            if (!isValidOptionKey(key)) {
                              return 'Letters only, up to 20';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: rows[i].value,
                          enabled: enabled,
                          maxLength: 60,
                          decoration: const InputDecoration(
                            labelText: 'Value',
                            counterText: '',
                          ),
                        ),
                      ),
                      if (enabled)
                        IconButton(
                          tooltip: 'Remove option',
                          icon: const Icon(Icons.close),
                          onPressed: () => controller.removeRow(i),
                        ),
                    ],
                  ),
            if (enabled && rows.length < 8)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Theme.of(context).colorScheme.primary,
                  ),
                  onPressed: controller.addRow,
                  icon: const Icon(Icons.add),
                  label: const Text('Add another option'),
                ),
              ),
          ],
        );
      },
    );
  }
}
