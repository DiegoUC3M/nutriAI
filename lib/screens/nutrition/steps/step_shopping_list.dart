import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/translations.dart';
import '../../../data/food_database.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/food_search.dart';
import '../nutrition_flow_screen.dart';

class StepShoppingList extends StatefulWidget {
  final List<DietDay>? dietDays;

  const StepShoppingList({super.key, required this.dietDays});

  static const checkedItemsPrefsKey = 'shopping_checked';

  static Future<void> preserveUnchangedCheckedItems({
    required List<DietDay> previousDiet,
    required List<DietDay> updatedDiet,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(checkedItemsPrefsKey);
    if (saved == null) return;
    try {
      final data = jsonDecode(saved) as Map<String, dynamic>;
      if (data['diet'] != _StepShoppingListState._signatureOf(previousDiet)) {
        return;
      }
      final prevAgg = _StepShoppingListState._aggregateDiet(previousDiet);
      final nextAgg = _StepShoppingListState._aggregateDiet(updatedDiet);
      final preserved = <String>[];
      for (final name in (data['checked'] as List).cast<String>()) {
        final prev = prevAgg[name];
        final next = nextAgg[name];
        if (prev == null || next == null) continue;
        final amountFits = next.totalGrams > 0 || prev.totalGrams > 0
            ? next.totalGrams <= prev.totalGrams
            : next.count <= prev.count;
        if (amountFits) {
          preserved.add(name);
        }
      }
      if (preserved.isEmpty) {
        await prefs.remove(checkedItemsPrefsKey);
      } else {
        await prefs.setString(
          checkedItemsPrefsKey,
          jsonEncode({
            'diet': _StepShoppingListState._signatureOf(updatedDiet),
            'checked': preserved,
          }),
        );
      }
    } catch (e) {
      debugPrint('Error preserving shopping list progress: $e');
    }
  }

  @override
  State<StepShoppingList> createState() => _StepShoppingListState();
}

class _StepShoppingListState extends State<StepShoppingList> {
  final Set<String> _checkedItems = {};
  final _searchController = TextEditingController();
  Map<String, List<_ShoppingEntry>>? _shoppingList;
  int _totalItems = 0;
  String? _dietSignature;
  bool _showOnlyPending = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant StepShoppingList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.dietDays != oldWidget.dietDays) {
      _checkedItems.clear();
      _shoppingList = null;
      _dietSignature = null;
      if (widget.dietDays == null || widget.dietDays!.isEmpty) {
        _searchController.clear();
      }
    }
  }

  void _buildList() {
    if (_shoppingList != null || widget.dietDays == null) return;
    _shoppingList = _generateShoppingList();
    _totalItems =
        _shoppingList!.values.fold<int>(0, (s, l) => s + l.length);
    _dietSignature = _signatureOf(widget.dietDays!);
    _restoreCheckedItems(_dietSignature!);
  }

  static String _signatureOf(List<DietDay> days) {
    final json = jsonEncode(days.map((d) => d.toJson()).toList());
    var hash = 0x811c9dc5;
    for (final unit in utf8.encode(json)) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16);
  }

  Future<void> _restoreCheckedItems(String signature) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(StepShoppingList.checkedItemsPrefsKey);
    if (saved == null || !mounted || signature != _dietSignature) return;
    try {
      final data = jsonDecode(saved) as Map<String, dynamic>;
      if (data['diet'] != signature) return;
      final names = _shoppingList!.values
          .expand((entries) => entries)
          .map((entry) => entry.name)
          .toSet();
      final restored =
          (data['checked'] as List).cast<String>().where(names.contains);
      setState(() => _checkedItems.addAll(restored));
    } catch (e) {
      debugPrint('Error loading shopping list progress: $e');
    }
  }

  Future<void> _saveCheckedItems() async {
    final signature = _dietSignature;
    if (signature == null) return;
    final checked = _checkedItems.toList();
    final prefs = await SharedPreferences.getInstance();
    if (checked.isEmpty) {
      await prefs.remove(StepShoppingList.checkedItemsPrefsKey);
    } else {
      await prefs.setString(
        StepShoppingList.checkedItemsPrefsKey,
        jsonEncode({'diet': signature, 'checked': checked}),
      );
    }
  }

  void _toggleItem(String name) {
    setState(() {
      if (!_checkedItems.remove(name)) _checkedItems.add(name);
    });
    _saveCheckedItems();
  }

  void _uncheckAll() {
    setState(_checkedItems.clear);
    _saveCheckedItems();
  }

  Future<void> _copyShoppingList() async {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final text = StringBuffer(l10n.shoppingListTitle);
    for (final category in _shoppingList!.entries) {
      text.write('\n\n${tr(category.key, locale)}');
      for (final entry in category.value) {
        text.write('\n• ${tr(entry.name, locale)} — ${entry.quantity}');
      }
    }

    var message = l10n.shoppingListCopied;
    try {
      await Clipboard.setData(ClipboardData(text: text.toString()));
    } on PlatformException {
      message = l10n.shoppingListCopyFailed;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    if (widget.dietDays == null || widget.dietDays!.isEmpty) {
      return Center(
        child: Text(
          l10n.generateDietFirst,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    _buildList();
    final checkedCount = _checkedItems.length;
    final progress = _totalItems > 0 ? checkedCount / _totalItems : 0.0;
    final categories = _shoppingList!.entries;
    final query = normalizeFoodSearch(_searchController.text.trim());
    final isSearching = query.isNotEmpty;
    final visibleCategories = _showOnlyPending || isSearching
        ? categories
            .map(
              (category) => MapEntry(
                category.key,
                category.value
                    .where((entry) {
                      return (!_showOnlyPending ||
                              !_checkedItems.contains(entry.name)) &&
                          (!isSearching ||
                              normalizeFoodSearch(tr(entry.name, locale))
                                  .contains(query));
                    })
                    .toList(),
              ),
            )
            .where((category) => category.value.isNotEmpty)
        : categories;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        // ─── Info banner ─────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.secondary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.secondary.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.shopping_cart_outlined,
                  color: AppColors.secondary, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.daysAndIngredients(widget.dietDays!.length, _totalItems),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.estimatedQuantities,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_totalItems > 0) ...[
          OutlinedButton.icon(
            onPressed: _copyShoppingList,
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: Text(l10n.copyShoppingList),
          ),
          const SizedBox(height: 14),
        ],

        // ─── Progress bar ────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.surfaceLight),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.purchasedProgress(checkedCount, _totalItems),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${(progress * 100).round()}%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: progress == 1.0
                          ? AppColors.success
                          : AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: AppColors.surfaceLight,
                  valueColor: AlwaysStoppedAnimation(
                    progress == 1.0 ? AppColors.success : AppColors.primary,
                  ),
                  minHeight: 6,
                ),
              ),
              if (checkedCount > 0)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _uncheckAll,
                    icon: const Icon(Icons.restart_alt, size: 16),
                    label: Text(l10n.uncheckAll),
                  ),
                ),
            ],
          ),
        ),
        if (_totalItems > 0) ...[
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilterChip(
              label: Text(l10n.showOnlyPendingShoppingItems),
              selected: _showOnlyPending,
              onSelected: (selected) =>
                  setState(() => _showOnlyPending = selected),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l10n.shoppingSearchLabel,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.clearShoppingSearch,
                      onPressed: () => setState(_searchController.clear),
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),
        ],
        const SizedBox(height: 12),

        if (isSearching && visibleCategories.isEmpty)
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.shoppingSearchNoResults,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          )
        else if (_showOnlyPending && progress == 1.0)
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.allShoppingItemsPurchased,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),

        // ─── Shopping categories ─────────────────────────────
        ...visibleCategories.map((category) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    tr(category.key, locale),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${category.value.length}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...category.value.map((entry) {
                final isChecked = _checkedItems.contains(entry.name);
                final borderRadius = BorderRadius.circular(10);
                return MergeSemantics(
                  child: Semantics(
                    checked: isChecked,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(bottom: 6),
                      decoration: BoxDecoration(
                        color: isChecked
                            ? AppColors.secondary.withValues(alpha: 0.06)
                            : AppColors.surface,
                        borderRadius: borderRadius,
                        border: Border.all(
                          color: isChecked
                              ? AppColors.secondary.withValues(alpha: 0.3)
                              : AppColors.surfaceLight,
                        ),
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          borderRadius: borderRadius,
                          onTap: () => _toggleItem(entry.name),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            child: Row(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: isChecked
                                        ? AppColors.secondary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: isChecked
                                          ? AppColors.secondary
                                          : AppColors.textMuted,
                                      width: 2,
                                    ),
                                  ),
                                  child: isChecked
                                      ? const Icon(Icons.check,
                                          size: 16, color: Colors.white)
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    tr(entry.name, locale),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: isChecked
                                          ? AppColors.textMuted
                                          : AppColors.textPrimary,
                                      decoration: isChecked
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                ),
                                Text(
                                  entry.quantity,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: isChecked
                                        ? AppColors.textMuted
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
            ],
          );
        }),
      ],
    );
  }

  // ─── Shopping list generation from diet data ──────────────

  static Map<String, _AggregatedItem> _aggregateDiet(List<DietDay> dietDays) {
    final Map<String, _AggregatedItem> aggregated = {};

    for (final day in dietDays) {
      for (final meal in day.meals) {
        for (final item in meal.items) {
          for (final ing in _extractIngredients(item)) {
            final existing = aggregated[ing.name];
            if (existing != null) {
              existing.totalGrams += ing.gramsPerServing;
              existing.count++;
            } else {
              aggregated[ing.name] = _AggregatedItem(
                count: 1,
                totalGrams: ing.gramsPerServing,
                category: ing.category,
                unit: ing.unit,
              );
            }
          }
        }
      }
    }
    return aggregated;
  }

  Map<String, List<_ShoppingEntry>> _generateShoppingList() {
    final aggregated = _aggregateDiet(widget.dietDays!);

    final result = <String, List<_ShoppingEntry>>{};
    for (final entry in aggregated.entries) {
      final data = entry.value;
      final quantity = _formatQuantity(entry.key, data);
      result.putIfAbsent(data.category, () => []);
      result[data.category]!.add(_ShoppingEntry(entry.key, quantity));
    }

    const order = [
      '🥩 Proteínas',
      '🥛 Lácteos',
      '🌾 Carbohidratos',
      '🥬 Verduras y frutas',
      '🥑 Grasas saludables',
      '🧴 Suplementos y otros',
    ];
    final sorted = <String, List<_ShoppingEntry>>{};
    for (final cat in order) {
      if (result.containsKey(cat)) {
        sorted[cat] = result[cat]!;
      }
    }
    for (final entry in result.entries) {
      sorted.putIfAbsent(entry.key, () => entry.value);
    }
    return sorted;
  }

  static List<_ExtractedIngredient> _extractIngredients(MealItem item) {
    final parts = item.name.split(' con ');

    if (parts.length >= 2) {
      final mainName = _cleanName(parts[0]);
      final secondaryName = _cleanName(parts.sublist(1).join(' con '));
      final mainCat = _inferCategory(
          mainName, item.protein * 0.65, item.carbs * 0.65, item.fat * 0.65);
      final secCat = _inferCategory(secondaryName, item.protein * 0.35,
          item.carbs * 0.35, item.fat * 0.35);
      final mainGrams = item.grams * 0.65;
      final secGrams = item.grams * 0.35;

      return [
        _ExtractedIngredient(mainName, mainGrams, mainCat, _unitForItem(mainName)),
        _ExtractedIngredient(secondaryName, secGrams, secCat, _unitForItem(secondaryName)),
      ];
    }

    final cleanedName = _cleanName(item.name);
    final category = _inferCategory(cleanedName, item.protein, item.carbs, item.fat);
    return [
      _ExtractedIngredient(cleanedName, item.grams, category, _unitForItem(cleanedName)),
    ];
  }

  static String _cleanName(String name) {
    // Quitar gramaje "(130g)"
    String clean = name.replaceAll(RegExp(r'\s*\([^)]*\)'), '');
    // Quitar métodos de cocción (incluye variantes de género)
    const methods = [
      'a la plancha', 'al horno', 'a la parrilla', 'al vapor',
      'salteado/a', 'salteado', 'salteada', 'salteadas', 'salteados',
      'cocido', 'cocida', 'cocidos', 'cocidas',
      'hervido', 'hervida', 'hervidos', 'hervidas',
      'frito', 'frita', 'fritos', 'fritas',
      'asado', 'asada', 'asados', 'asadas',
    ];
    for (final method in methods) {
      clean = clean.replaceAll(RegExp('\\s+${RegExp.escape(method)}', caseSensitive: false), '');
    }
    return clean.trim();
  }

  static String _inferCategory(String name, double protein, double carbs, double fat) {
    final food = foodByName[name];
    if (food != null) return shoppingLabel(food.category);

    // Fallback: heurística por macros para items desconocidos
    final total = protein + carbs + fat;
    if (total == 0) return '🧴 Suplementos y otros';
    if (protein / total > 0.45) return '🥩 Proteínas';
    if (carbs / total > 0.5) return '🌾 Carbohidratos';
    if (fat / total > 0.45) return '🥑 Grasas saludables';
    return '🧴 Suplementos y otros';
  }

  static String _unitForItem(String name) {
    final food = foodByName[name];
    if (food != null) return food.defaultUnit;
    return 'g';
  }

  String _formatQuantity(String name, _AggregatedItem data) {
    final totalAmount = data.totalGrams;
    if (data.unit == 'ud') {
      final food = foodByName[name]!;
      final gramsPerUnit = food.gramsPerUnit ?? food.defaultServingG;
      final count = totalAmount > 0
          ? (totalAmount / gramsPerUnit).ceil()
          : data.count;
      final locale = Localizations.localeOf(context);
      if (locale.languageCode == 'en') {
        return '$count ${count == 1 ? 'unit' : 'units'}';
      }
      return '$count ${count == 1 ? 'unidad' : 'unidades'}';
    }
    if (data.unit == 'ml') {
      if (totalAmount >= 1000) return '${(totalAmount / 1000).toStringAsFixed(1)} L';
      return '${totalAmount.round()} ml';
    }
    if (totalAmount >= 1000) return '${(totalAmount / 1000).toStringAsFixed(1)} kg';
    return '${totalAmount.round()} g';
  }
}

class _ShoppingEntry {
  final String name;
  final String quantity;
  const _ShoppingEntry(this.name, this.quantity);
}

class _ExtractedIngredient {
  final String name;
  final double gramsPerServing;
  final String category;
  final String unit;
  const _ExtractedIngredient(this.name, this.gramsPerServing, this.category, this.unit);
}

class _AggregatedItem {
  int count;
  double totalGrams;
  final String category;
  final String unit;
  _AggregatedItem({required this.count, required this.totalGrams, required this.category, required this.unit});
}
