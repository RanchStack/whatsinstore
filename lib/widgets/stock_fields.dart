import 'package:flutter/material.dart';
import 'package:whats_in_store_app/models/product.dart';
import 'package:whats_in_store_app/models/stock_level.dart';

class StockFieldsController {
  final price = TextEditingController();
  final quantity = TextEditingController();
  StockLevel? level;

  /// Only call after the form validated.
  StockReportInput get value {
    final p = price.text.trim();
    final q = quantity.text.trim();
    return StockReportInput(
      stockLevel: level,
      price: p.isEmpty ? null : double.parse(p),
      quantity: q.isEmpty ? null : int.parse(q),
    );
  }

  void dispose() {
    price.dispose();
    quantity.dispose();
  }
}

/// Stock level, price and quantity inputs.
class StockFields extends StatefulWidget {
  final StockFieldsController controller;

  const StockFields({required this.controller, super.key});

  @override
  State<StockFields> createState() => _StockFieldsState();
}

class _StockFieldsState extends State<StockFields> {
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Column(
      children: [
        DropdownButtonFormField<StockLevel?>(
          key: const ValueKey('level'),
          initialValue: c.level,
          decoration: const InputDecoration(labelText: 'Stock Level'),
          items: [
            const DropdownMenuItem<StockLevel?>(value: null, child: Text(' ')),
            for (final level in StockLevel.values)
              DropdownMenuItem<StockLevel?>(
                value: level,
                child: Text(level.label),
              ),
          ],
          onChanged: (value) => setState(() => c.level = value),
        ),
        TextFormField(
          key: const ValueKey('price'),
          controller: c.price,
          decoration: const InputDecoration(labelText: 'Price'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (value) {
            final v = value?.trim() ?? '';
            if (v.isEmpty) return null;
            final price = double.tryParse(v);
            if (price == null || price < 0) return 'Enter a valid price';
            return null;
          },
        ),
        TextFormField(
          key: const ValueKey('qty'),
          controller: c.quantity,
          decoration: const InputDecoration(labelText: 'Quantity'),
          keyboardType: TextInputType.number,
          validator: (value) {
            final v = value?.trim() ?? '';
            if (v.isEmpty) return null;
            final qty = int.tryParse(v);
            if (qty == null || qty < 0) return 'Enter a whole number';
            return null;
          },
        ),
      ],
    );
  }
}

/// Barcode: 8–14 digits (UPC/EAN), optional.
String? validateBarcode(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return null;
  return RegExp(r'^[0-9]{8,14}$').hasMatch(v) ? null : '8–14 digits';
}
