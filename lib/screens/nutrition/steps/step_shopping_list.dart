import 'dart:convert';
import 'dart:math' as math;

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
  final Widget? emptyPlan;

  const StepShoppingList({super.key, required this.dietDays, this.emptyPlan});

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
      if (data['diet'] != dietPlanSignature(previousDiet)) {
        return;
      }
      final prevAgg = _itemsById(previousDiet);
      final nextAgg = _itemsById(updatedDiet);
      final preserved = <String>[];
      for (final key in (data['checked'] as List? ?? const []).cast<String>()) {
        final prev = _lookup(prevAgg, key);
        final next = _lookup(nextAgg, key);
        if (prev == null || next == null) continue;
        // Keep the tick only if what was bought still covers the new plan.
        if (next.grams <= prev.grams) preserved.add(next.id);
      }
      final preservedRanges = <String, List<String>>{};
      final rawRanges = data['ranges'];
      if (rawRanges is Map) {
        for (final entry in rawRanges.entries) {
          final rangeKey = entry.key;
          final rawIds = entry.value;
          if (rangeKey is! String || rawIds is! List) continue;
          final parsed = _parseRangeKey(rangeKey);
          if (parsed == null) continue;
          final (start, end) = parsed;
          if (start < 0 ||
              end < start ||
              end >= previousDiet.length ||
              end >= updatedDiet.length) {
            continue;
          }
          final prevRangeAgg = _itemsById(previousDiet.sublist(start, end + 1));
          final nextRangeAgg = _itemsById(updatedDiet.sublist(start, end + 1));
          final rangePreserved = <String>[];
          for (final itemKey in rawIds.cast<String>()) {
            final prev = _lookup(prevRangeAgg, itemKey);
            final next = _lookup(nextRangeAgg, itemKey);
            if (prev == null || next == null) continue;
            if (next.grams <= prev.grams) rangePreserved.add(next.id);
          }
          if (rangePreserved.isNotEmpty) {
            preservedRanges[rangeKey] = rangePreserved;
          }
        }
      }
      if (preserved.isEmpty && preservedRanges.isEmpty) {
        await prefs.remove(checkedItemsPrefsKey);
      } else {
        await prefs.setString(
          checkedItemsPrefsKey,
          jsonEncode({
            'diet': dietPlanSignature(updatedDiet),
            'checked': preserved,
            if (preservedRanges.isNotEmpty) 'ranges': preservedRanges,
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

  static (int, int)? _parseRangeKey(String key) {
    final parts = key.split('-');
    if (parts.length != 2) return null;
    final start = int.tryParse(parts[0]);
    final end = int.tryParse(parts[1]);
    if (start == null || end == null) return null;
    return (start, end);
  }

  @override
  State<StepShoppingList> createState() => _StepShoppingListState();
}

class _StepShoppingListState extends State<StepShoppingList> {
  static const _customItemsPrefsKey = 'shopping_custom_items';

  final Set<String> _fullCheckedItems = {};
  final Map<String, Set<String>> _rangeCheckedItems = {};
  final _customItems = <({String name, bool checked})>[];
  final _searchController = TextEditingController();
  SharedPreferences? _customItemsPrefs;
  Map<String, List<ShoppingListItem>>? _shoppingList;
  int _totalItems = 0;
  String? _dietSignature;
  bool _hasRestoredForSignature = false;
  int _saveSeq = 0;
  int _startDayIndex = 0;
  int _endDayIndex = 0;
  bool _showOnlyPending = false;

  int get _dayCount => widget.dietDays?.length ?? 0;

  bool get _isFullRange =>
      _dayCount <= 1 || (_startDayIndex == 0 && _endDayIndex == _dayCount - 1);

  String get _rangeKey => '$_startDayIndex-$_endDayIndex';

  List<DietDay> get _selectedDays => _isFullRange
      ? widget.dietDays!
      : widget.dietDays!.sublist(_startDayIndex, _endDayIndex + 1);

  Set<String> get _activeCheckedItems => _isFullRange
      ? _fullCheckedItems
      : (_rangeCheckedItems[_rangeKey] ?? const {});

  Iterable<MapEntry<String, List<ShoppingListItem>>> get _categories =>
      _shoppingList?.entries ?? const [];

  @override
  void initState() {
    super.initState();
    _restoreCustomItems();
  }

  Future<void> _restoreCustomItems() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final saved = prefs.getString(_customItemsPrefsKey);
    final items = <({String name, bool checked})>[];
    if (saved != null) {
      try {
        if (jsonDecode(saved) case final List<dynamic> entries) {
          for (final entry in entries) {
            if (entry case {'name': String name, 'checked': bool checked}) {
              items.add((name: name, checked: checked));
            }
          }
        }
      } on FormatException {
        debugPrint('Unable to restore custom shopping items');
      }
    }
    setState(() {
      _customItemsPrefs = prefs;
      _customItems.addAll(items);
    });
  }

  Future<void> _saveCustomItems() async {
    await _customItemsPrefs!.setString(
      _customItemsPrefsKey,
      jsonEncode([
        for (final item in _customItems)
          {'name': item.name, 'checked': item.checked},
      ]),
    );
  }

  Future<void> _addCustomItem() async {
    final l10n = AppLocalizations.of(context)!;
    var name = '';
    final added = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l10n.addCustomShoppingItem),
          content: TextField(
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(labelText: l10n.customShoppingItemName),
            onChanged: (value) => setDialogState(() => name = value.trim()),
            onSubmitted: (_) {
              if (name.isNotEmpty) Navigator.pop(dialogContext, name);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                MaterialLocalizations.of(dialogContext).cancelButtonLabel,
              ),
            ),
            FilledButton(
              onPressed: name.isEmpty
                  ? null
                  : () => Navigator.pop(dialogContext, name),
              child: Text(l10n.addCustomShoppingItemAction),
            ),
          ],
        ),
      ),
    );
    if (!mounted || added == null) return;
    setState(() => _customItems.add((name: added, checked: false)));
    await _saveCustomItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant StepShoppingList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.dietDays != oldWidget.dietDays) {
      _fullCheckedItems.clear();
      _rangeCheckedItems.clear();
      _shoppingList = null;
      _totalItems = 0;
      _dietSignature = null;
      _hasRestoredForSignature = false;
      _startDayIndex = 0;
      _endDayIndex = math.max(0, (widget.dietDays?.length ?? 1) - 1);
      if (widget.dietDays == null || widget.dietDays!.isEmpty) {
        _searchController.clear();
      }
    }
  }

  void _buildList() {
    final days = widget.dietDays;
    if (days == null || days.isEmpty) return;
    if (_dietSignature == null) {
      _startDayIndex = 0;
      _endDayIndex = days.length - 1;
      _dietSignature = dietPlanSignature(days);
      _hasRestoredForSignature = false;
    }
    if (_shoppingList == null) {
      _shoppingList = buildShoppingList(_selectedDays);
      _totalItems =
          _shoppingList!.values.fold<int>(0, (s, l) => s + l.length);
    }
    if (!_hasRestoredForSignature) {
      _hasRestoredForSignature = true;
      _restoreCheckedItems(_dietSignature!, days);
    }
  }

  void _setDayRange(int start, int end) {
    if (_dayCount <= 1) return;
    final clampedStart = start.clamp(0, _dayCount - 1);
    final clampedEnd = end.clamp(clampedStart, _dayCount - 1);
    if (clampedStart == _startDayIndex && clampedEnd == _endDayIndex) return;
    setState(() {
      _startDayIndex = clampedStart;
      _endDayIndex = clampedEnd;
      _shoppingList = buildShoppingList(_selectedDays);
      _totalItems =
          _shoppingList!.values.fold<int>(0, (s, l) => s + l.length);
    });
  }

  Future<void> _restoreCheckedItems(
    String signature,
    List<DietDay> allDays,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(StepShoppingList.checkedItemsPrefsKey);
    if (saved == null || !mounted || signature != _dietSignature) return;
    try {
      final data = jsonDecode(saved) as Map<String, dynamic>;
      if (data['diet'] != signature) return;
      final allItems = StepShoppingList._itemsById(allDays);
      final restoredFull = (data['checked'] as List? ?? const [])
          .cast<String>()
          .map((key) => StepShoppingList._lookup(allItems, key)?.id)
          .nonNulls
          .toList();

      final restoredRanges = <String, Set<String>>{};
      final rawRanges = data['ranges'];
      if (rawRanges is Map) {
        for (final entry in rawRanges.entries) {
          final key = entry.key;
          final rawIds = entry.value;
          if (key is! String || rawIds is! List) continue;
          final parsed = StepShoppingList._parseRangeKey(key);
          if (parsed == null) continue;
          final (start, end) = parsed;
          if (start < 0 || end < start || end >= allDays.length) continue;
          final rangeItems = StepShoppingList._itemsById(
            allDays.sublist(start, end + 1),
          );
          final ids = rawIds
              .cast<String>()
              .map((id) => StepShoppingList._lookup(rangeItems, id)?.id)
              .nonNulls
              .toSet();
          if (ids.isNotEmpty) {
            restoredRanges[key] = ids;
          }
        }
      }

      if (restoredFull.isEmpty && restoredRanges.isEmpty) return;
      setState(() {
        _fullCheckedItems.addAll(restoredFull);
        for (final entry in restoredRanges.entries) {
          _rangeCheckedItems
              .putIfAbsent(entry.key, () => <String>{})
              .addAll(entry.value);
        }
      });
    } catch (e) {
      debugPrint('Error loading shopping list progress: $e');
    }
  }

  Future<void> _saveCheckedItems() async {
    final signature = _dietSignature;
    if (signature == null) return;
    final seq = ++_saveSeq;
    final checked = _fullCheckedItems.toList();
    final ranges = <String, List<String>>{
      for (final entry in _rangeCheckedItems.entries)
        if (entry.value.isNotEmpty) entry.key: entry.value.toList(),
    };
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || seq != _saveSeq || signature != _dietSignature) return;
    if (checked.isEmpty && ranges.isEmpty) {
      await prefs.remove(StepShoppingList.checkedItemsPrefsKey);
    } else {
      await prefs.setString(
        StepShoppingList.checkedItemsPrefsKey,
        jsonEncode({
          'diet': signature,
          'checked': checked,
          if (ranges.isNotEmpty) 'ranges': ranges,
        }),
      );
    }
  }

  void _toggleItem(String id) {
    setState(() {
      final target = _isFullRange
          ? _fullCheckedItems
          : _rangeCheckedItems.putIfAbsent(_rangeKey, () => <String>{});
      if (!target.remove(id)) target.add(id);
      if (!_isFullRange && target.isEmpty) {
        _rangeCheckedItems.remove(_rangeKey);
      }
    });
    _saveCheckedItems();
  }

  Future<void> _confirmUncheckAll() async {
    final diet = widget.dietDays;
    final rangeKey = _rangeKey;
    final wasFullRange = _isFullRange;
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

    setState(() {
      if (wasFullRange) {
        _fullCheckedItems.clear();
      } else {
        _rangeCheckedItems.remove(rangeKey);
      }
    });
    await _saveCheckedItems();
  }

  Future<void> _copyShoppingList() => _copyShoppingItems(onlyRemaining: false);

  Future<void> _copyRemainingItems() => _copyShoppingItems(onlyRemaining: true);

  Future<void> _copyShoppingItems({required bool onlyRemaining}) async {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final checkedItems = _activeCheckedItems;
    final heading = _isFullRange
        ? l10n.shoppingListTitle
        : _startDayIndex == _endDayIndex
            ? l10n.shoppingListSingleDayTitle(_startDayIndex + 1)
            : l10n.shoppingListRangeTitle(
                _startDayIndex + 1,
                _endDayIndex + 1,
              );
    final text = StringBuffer(heading);
    for (final category in _categories) {
      final items = onlyRemaining
          ? category.value.where((item) => !checkedItems.contains(item.id))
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
    final customItems = onlyRemaining
        ? _customItems.where((item) => !item.checked)
        : _customItems;
    if (customItems.isNotEmpty) {
      text.write('\n\n${l10n.customShoppingItems}');
      for (final item in customItems) {
        text.write('\n• ${item.name}');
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

  Future<void> _showShoppingItemUses(ShoppingListItem item) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final startDayIndex = _startDayIndex;
    final uses = shoppingItemUses(_selectedDays, item.id).toList();

    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.shoppingItemUsesFor(tr(item.name, locale))),
        scrollable: true,
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final use in uses)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(mealItemDisplayName(use.item, locale)),
                  subtitle: Text(
                    '${l10n.dayN(startDayIndex + use.dayIndex + 1)}'
                    ' · ${tr(use.mealName, locale)}',
                  ),
                  trailing: use.grams <= 0
                      ? null
                      : Text(
                          formatShoppingUseQuantity(item.id, use.grams, locale),
                        ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
    );
  }

  Widget _buildDayRangeSelector(AppLocalizations l10n, int totalDays) {
    final weekCount = (totalDays / 7).ceil();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.date_range_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.shoppingDayRange,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (totalDays <= 7 && !_isFullRange)
                TextButton(
                  onPressed: () => _setDayRange(0, totalDays - 1),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(l10n.shoppingAllDays),
                ),
            ],
          ),
          if (totalDays > 7) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: Text(l10n.shoppingAllDays),
                  selected: _isFullRange,
                  onSelected: (_) => _setDayRange(0, totalDays - 1),
                  visualDensity: VisualDensity.compact,
                ),
                for (var week = 0; week < weekCount; week++)
                  Builder(
                    builder: (context) {
                      final weekStart = week * 7;
                      final weekEnd = math.min((week + 1) * 7 - 1, totalDays - 1);
                      final isSelected = _startDayIndex == weekStart &&
                          _endDayIndex == weekEnd;
                      return ChoiceChip(
                        label: Text(l10n.shoppingWeekN(week + 1)),
                        selected: isSelected,
                        onSelected: (_) => _setDayRange(weekStart, weekEnd),
                        visualDensity: VisualDensity.compact,
                      );
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _DayDropdown(
                  dropdownKey: const Key('shopping_from_day_dropdown'),
                  label: l10n.shoppingFromDay,
                  value: _startDayIndex,
                  totalDays: totalDays,
                  dayLabel: (index) => l10n.dayN(index + 1),
                  onChanged: (newStart) {
                    if (newStart == null) return;
                    _setDayRange(
                      newStart,
                      newStart > _endDayIndex ? newStart : _endDayIndex,
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DayDropdown(
                  dropdownKey: const Key('shopping_to_day_dropdown'),
                  label: l10n.shoppingToDay,
                  value: _endDayIndex,
                  totalDays: totalDays,
                  dayLabel: (index) => l10n.dayN(index + 1),
                  onChanged: (newEnd) {
                    if (newEnd == null) return;
                    _setDayRange(
                      newEnd < _startDayIndex ? newEnd : _startDayIndex,
                      newEnd,
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);

    _buildList();
    final checkedItems = _activeCheckedItems;
    final checkedCount = checkedItems.length;
    final progress = _totalItems > 0 ? checkedCount / _totalItems : 0.0;
    final categories = _categories;
    final itemCount = _totalItems + _customItems.length;
    final purchasedCount =
        checkedCount + _customItems.where((item) => item.checked).length;
    final query = normalizeFoodSearch(_searchController.text.trim());
    final isSearching = query.isNotEmpty;
    final visibleCustomItems = _customItems.indexed.where(
      (entry) =>
          (!_showOnlyPending || !entry.$2.checked) &&
          (!isSearching || normalizeFoodSearch(entry.$2.name).contains(query)),
    );
    final visibleCategories = _showOnlyPending || isSearching
        ? categories
              .map(
                (category) => MapEntry(
                  category.key,
                  category.value.where((entry) {
                    return (!_showOnlyPending ||
                            !checkedItems.contains(entry.id)) &&
                        (!isSearching ||
                            normalizeFoodSearch(
                              tr(entry.name, locale),
                            ).contains(query));
                  }).toList(),
                ),
              )
              .where((category) => category.value.isNotEmpty)
        : categories;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        // ─── Info banner ─────────────────────────────────────
        if (_dayCount > 0)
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
                const Icon(
                  Icons.shopping_cart_outlined,
                  color: AppColors.secondary,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.daysAndIngredients(
                          _selectedDays.length,
                          _totalItems,
                        ),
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
        if (_dayCount > 0) const SizedBox(height: 14),
        if (_dayCount > 1) ...[
          _buildDayRangeSelector(l10n, _dayCount),
          const SizedBox(height: 14),
        ],
        if (itemCount > 0) ...[
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _copyShoppingList,
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  label: Text(
                    l10n.copyShoppingList,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: l10n.addCustomShoppingItem,
                onPressed: _customItemsPrefs == null ? null : _addCustomItem,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          if (purchasedCount > 0 && purchasedCount < itemCount) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _copyRemainingItems,
              icon: const Icon(Icons.copy_outlined, size: 18),
              label: Text(l10n.copyRemainingShoppingItems),
            ),
          ],
          const SizedBox(height: 14),
        ] else ...[
          OutlinedButton.icon(
            onPressed: _customItemsPrefs == null ? null : _addCustomItem,
            icon: const Icon(Icons.add),
            label: Text(l10n.addCustomShoppingItem),
          ),
          if (_dayCount == 0)
            widget.emptyPlan ?? Center(child: Text(l10n.generateDietFirst)),
        ],

        // ─── Progress bar ────────────────────────────────────
        if (_dayCount > 0)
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
        if (itemCount > 0) ...[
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
              labelText: _customItems.isEmpty
                  ? l10n.shoppingSearchLabel
                  : l10n.shoppingSearchAllItemsLabel,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: _customItems.isEmpty
                          ? l10n.clearShoppingSearch
                          : l10n.clearShoppingSearchAllItems,
                      onPressed: () => setState(_searchController.clear),
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),
        ],
        const SizedBox(height: 12),

        if (isSearching &&
            visibleCategories.isEmpty &&
            visibleCustomItems.isEmpty)
          Semantics(
            liveRegion: true,
            child: Text(
              _customItems.isEmpty
                  ? l10n.shoppingSearchNoResults
                  : l10n.shoppingSearchAllItemsNoResults,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          )
        else if (_showOnlyPending &&
            itemCount > 0 &&
            purchasedCount == itemCount)
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.allShoppingItemsPurchased,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),

        if (visibleCustomItems.isNotEmpty) ...[
          Text(
            l10n.customShoppingItems,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          for (final (index, item) in visibleCustomItems)
            Row(
              children: [
                Expanded(
                  child: CheckboxListTile(
                    title: Text(item.name),
                    value: item.checked,
                    onChanged: (value) async {
                      setState(() {
                        _customItems[index] = (
                          name: item.name,
                          checked: value!,
                        );
                      });
                      await _saveCustomItems();
                    },
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                IconButton(
                  tooltip: l10n.removeCustomShoppingItem(item.name),
                  onPressed: () async {
                    setState(() => _customItems.removeAt(index));
                    await _saveCustomItems();
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          const SizedBox(height: 16),
        ],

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
                final isChecked = checkedItems.contains(entry.id);
                final borderRadius = BorderRadius.circular(10);
                final checkboxTile = MergeSemantics(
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
                return Row(
                  children: [
                    Expanded(child: checkboxTile),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: IconButton(
                        tooltip: l10n.shoppingItemUsesFor(tr(entry.name, locale)),
                        onPressed: () => _showShoppingItemUses(entry),
                        icon: const Icon(Icons.receipt_long_outlined),
                      ),
                    ),
                  ],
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

class _DayDropdown extends StatelessWidget {
  final Key dropdownKey;
  final String label;
  final int value;
  final int totalDays;
  final String Function(int index) dayLabel;
  final ValueChanged<int?> onChanged;

  const _DayDropdown({
    required this.dropdownKey,
    required this.label,
    required this.value,
    required this.totalDays,
    required this.dayLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        Semantics(
          label: label,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.surfaceLight),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                key: dropdownKey,
                value: value,
                isExpanded: true,
                isDense: true,
                dropdownColor: AppColors.surface,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                items: [
                  for (var index = 0; index < totalDays; index++)
                    DropdownMenuItem<int>(
                      value: index,
                      child: Text(dayLabel(index)),
                    ),
                ],
                onChanged: onChanged,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
