import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Maps main category names to Material Symbols Outlined icons as specified.
IconData categoryIconForName(String? mainCategoryName) {
  final normalized = mainCategoryName?.trim().toLowerCase() ?? '';
  return switch (normalized) {
    'market' => Symbols.shopping_cart,
    'bills' => Symbols.bolt,
    'health' => Symbols.medical_services,
    'supplies' => Symbols.home_repair_service,
    _ => Symbols.category,
  };
}
