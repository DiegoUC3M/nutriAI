import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/translations.dart';
import '../../../models/diet_plan.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/food_search.dart';
import '../../../utils/shopping_list.dart';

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
      final prevAgg = _itemsById(previousDiet);
      final nextAgg = _itemsById(updatedDiet);
      final preserved = <String>[];
      for (final key in (data['checked'] as List).cast<String>()) {
        final prev = _lookup(prevAgg, key);
        final next = _lookup(nextAgg, key);
        if (prev == null || next == null) continue;
        // Keep the tick only if what was bought still covers the new plan.
        if (next.grams <= prev.grams) preserved.add(next.id);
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

  static Map<String, ShoppingListItem> _itemsById(List<DietDay> diet) => {
        for (final item in buildShoppingList(diet).values.expand((l) => l))
          item.id: item,
      };

  /// Ticks are stored by food id; versions before 1.0.8 stored the
  /// Spanish food name, which still matches here.
  static ShoppingListItem? _lookup(
    Map<String, ShoppingListItem> items,
    String key,
  ) =>
      items[key] ?? items.values.where((i) => i.name == key).firstOrNull;

  @override
  State<StepShoppingList> createState() => _StepShoppingListState();
}

class _StepShoppingListState extends State<StepShoppingList> {
  final Set<String> _checkedItems = {};
  final _searchController = TextEditingController();
  Map<String, List<ShoppingListItem>>? _shoppingList;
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
    _shoppingList = buildShoppingList(widget.dietDays!);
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
      final items = {
        for (final item in _shoppingList!.values.expand((l) => l)) item.id: item,
      };
      final restored = (data['checked'] as List)
          .cast<String>()
          .map((key) => StepShoppingList._lookup(items, key)?.id)
          .nonNulls;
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

  void _toggleItem(String id) {
    setState(() {
      if (!_checkedItems.remove(id)) _checkedItems.add(id);
    });
    _saveCheckedItems();
  }

  Future<void> _confirmUncheckAll() async {
    final diet = widget.dietDays;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.uncheckAllTitle),
        content: Text(l10n.uncheckAllMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.uncheckAll),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || widget.dietDays != diet) return;

    setState(_checkedItems.clear);
    await _saveCheckedItems();
  }

  Future<void> _copyShoppingList() => _copyShoppingItems(onlyRemaining: false);

  Future<void> _copyRemainingItems() => _copyShoppingItems(onlyRemaining: true);

  Future<void> _copyShoppingItems({required bool onlyRemaining}) async {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final text = StringBuffer(l10n.shoppingListTitle);
    for (final category in _shoppingList!.entries) {
      final items = onlyRemaining
          ? category.value.where((item) => !_checkedItems.contains(item.id))
          : category.value;
      if (items.isEmpty) continue;
      text.write('\n\n${tr(category.key, locale)}');
      for (final entry in items) {
        text.write(
          '\n• ${tr(entry.name, locale)} — '
          '${formatShoppingQuantity(entry, locale)}',
        );
      }
    }

    var message = onlyRemaining
        ? l10n.remainingShoppingItemsCopied
        : l10n.shoppingListCopied;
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
                              !_checkedItems.contains(entry.id)) &&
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
          if (checkedCount > 0 && checkedCount < _totalItems) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _copyRemainingItems,
              icon: const Icon(Icons.copy_outlined, size: 18),
              label: Text(l10n.copyRemainingShoppingItems),
            ),
          ],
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
                    onPressed: _confirmUncheckAll,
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
                  Flexible(
                    child: Text(
                      tr(category.key, locale),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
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
                final isChecked = _checkedItems.contains(entry.id);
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
                          onTap: () => _toggleItem(entry.id),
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
                                  formatShoppingQuantity(entry, locale),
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
}
