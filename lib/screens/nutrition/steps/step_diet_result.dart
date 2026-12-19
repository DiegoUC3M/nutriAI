import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/translations.dart';
import '../../../services/ad_service.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/food_search.dart';
import '../../../utils/meal_planner.dart';
import '../../../models/diet_plan.dart';

class StepDietResult extends StatefulWidget {
  final List<DietDay>? dietDays;
  final MealPlanConfig? planConfig;
  final bool isGenerating;
  final String? loadingMessage;
  final String? errorMessage;
  final VoidCallback onRegenerate;
  final VoidCallback? onNewDiet;
  final ValueChanged<int>? onRegenerateDay;
  final void Function(int dayIndex, int mealIndex)? onRegenerateMeal;
  final VoidCallback onGoToShoppingList;

  const StepDietResult({
    super.key,
    required this.dietDays,
    this.planConfig,
    required this.isGenerating,
    this.loadingMessage,
    this.errorMessage,
    required this.onRegenerate,
    required this.onNewDiet,
    this.onRegenerateDay,
    this.onRegenerateMeal,
    required this.onGoToShoppingList,
  });

  static const completedMealsPrefsKey = 'diet_completed_meals';

  static int _migrationGeneration = 0;

  static Future<void> clearCompletedMeals() async {
    _migrationGeneration++;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(completedMealsPrefsKey);
  }

  static String mealCompletionKey(int dayIndex, int mealIndex) =>
      '$dayIndex:$mealIndex';

  static (int, int)? _parseMealKey(String key) {
    final parts = key.split(':');
    if (parts.length != 2) return null;
    final dayIndex = int.tryParse(parts[0]);
    final mealIndex = int.tryParse(parts[1]);
    if (dayIndex == null || mealIndex == null) return null;
    return (dayIndex, mealIndex);
  }

  /// Keeps meal checkmarks for untouched days (and untouched meals on a
  /// single-meal swap) after part of the plan is regenerated.
  static Future<void> preserveUnchangedCompletedMeals({
    required List<DietDay> previousDiet,
    required List<DietDay> updatedDiet,
    required int replacedDayIndex,
    int? replacedMealIndex,
  }) async {
    _migrationGeneration++;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(completedMealsPrefsKey);
    if (saved == null) return;
    try {
      final previousSignature = dietPlanSignature(previousDiet);
      final updatedSignature = dietPlanSignature(updatedDiet);
      final data = jsonDecode(saved) as Map<String, dynamic>;
      if (data['diet'] != previousSignature) {
        return;
      }
      final preserved = <String>[];
      for (final rawKey in (data['completed'] as List).cast<String>()) {
        final parsed = _parseMealKey(rawKey);
        if (parsed == null) continue;
        final (dayIndex, mealIndex) = parsed;
        if (dayIndex < 0 || dayIndex >= updatedDiet.length) continue;
        if (mealIndex < 0 || mealIndex >= updatedDiet[dayIndex].meals.length) {
          continue;
        }
        if (dayIndex == replacedDayIndex &&
            (replacedMealIndex == null || mealIndex == replacedMealIndex)) {
          continue;
        }
        preserved.add(mealCompletionKey(dayIndex, mealIndex));
      }
      if (preserved.isEmpty) {
        await prefs.remove(completedMealsPrefsKey);
      } else {
        await prefs.setString(
          completedMealsPrefsKey,
          jsonEncode({
            'diet': updatedSignature,
            'completed': preserved,
          }),
        );
      }
    } catch (e) {
      debugPrint('Error preserving completed meals: $e');
    }
  }

  @override
  State<StepDietResult> createState() => _StepDietResultState();
}

class _StepDietResultState extends State<StepDietResult> {
  int _selectedDay = 0;
  final _dayChipKeys = <int, GlobalKey>{};
  final _mealCardKeys = <int, GlobalKey>{};
  final _mealsScrollController = ScrollController();
  final Set<String> _completedMeals = {};
  String? _dietSignature;
  int _dietGeneration = StepDietResult._migrationGeneration;
  int _saveSeq = 0;

  @override
  void initState() {
    super.initState();
    _syncCompletedMeals();
  }

  @override
  void dispose() {
    _mealsScrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant StepDietResult oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A freshly generated plan starts on day 1; regenerating a single day or
    // meal keeps the day the user is looking at.
    if (oldWidget.dietDays == null && widget.dietDays != null) {
      _selectedDay = 0;
    }
    if (widget.dietDays != oldWidget.dietDays) {
      _syncCompletedMeals();
    }
  }

  void _syncCompletedMeals() {
    _completedMeals.clear();
    _dietSignature = null;
    _dietGeneration = StepDietResult._migrationGeneration;
    final days = widget.dietDays;
    if (days == null || days.isEmpty) return;
    final signature = dietPlanSignature(days);
    _dietSignature = signature;
    _restoreCompletedMeals(signature, days);
  }

  Future<void> _restoreCompletedMeals(
    String signature,
    List<DietDay> days,
  ) async {
    final generation = _dietGeneration;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(StepDietResult.completedMealsPrefsKey);
    if (saved == null ||
        !mounted ||
        signature != _dietSignature ||
        generation != StepDietResult._migrationGeneration) {
      return;
    }
    try {
      final data = jsonDecode(saved) as Map<String, dynamic>;
      if (data['diet'] != signature) return;
      final restored = <String>[];
      for (final rawKey in (data['completed'] as List).cast<String>()) {
        final parsed = StepDietResult._parseMealKey(rawKey);
        if (parsed == null) continue;
        final (dayIndex, mealIndex) = parsed;
        if (dayIndex < 0 || dayIndex >= days.length) continue;
        if (mealIndex < 0 || mealIndex >= days[dayIndex].meals.length) continue;
        restored.add(StepDietResult.mealCompletionKey(dayIndex, mealIndex));
      }
      if (restored.isEmpty) return;
      setState(() => _completedMeals.addAll(restored));
    } catch (e) {
      debugPrint('Error loading completed meals: $e');
    }
  }

  Future<void> _saveCompletedMeals() async {
    final signature = _dietSignature;
    final generation = _dietGeneration;
    if (signature == null || generation != StepDietResult._migrationGeneration) {
      return;
    }
    final seq = ++_saveSeq;
    final completed = _completedMeals.toList();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted ||
        seq != _saveSeq ||
        signature != _dietSignature ||
        generation != StepDietResult._migrationGeneration) {
      return;
    }
    if (completed.isEmpty) {
      await prefs.remove(StepDietResult.completedMealsPrefsKey);
    } else {
      await prefs.setString(
        StepDietResult.completedMealsPrefsKey,
        jsonEncode({'diet': signature, 'completed': completed}),
      );
    }
  }

  void _toggleMealCompleted(int dayIndex, int mealIndex) {
    final key = StepDietResult.mealCompletionKey(dayIndex, mealIndex);
    setState(() {
      if (!_completedMeals.remove(key)) {
        _completedMeals.add(key);
      }
    });
    _saveCompletedMeals();
  }

  bool _isMealCompleted(int dayIndex, int mealIndex) =>
      _completedMeals.contains(
        StepDietResult.mealCompletionKey(dayIndex, mealIndex),
      );

  bool _isDayCompleted(int dayIndex, DietDay day) {
    if (day.meals.isEmpty) return false;
    for (var i = 0; i < day.meals.length; i++) {
      if (!_isMealCompleted(dayIndex, i)) return false;
    }
    return true;
  }

  ({int day, int meal})? _firstPendingMeal(List<DietDay> days) {
    for (var day = 0; day < days.length; day++) {
      for (var meal = 0; meal < days[day].meals.length; meal++) {
        if (!_isMealCompleted(day, meal)) return (day: day, meal: meal);
      }
    }
    return null;
  }

  String _formatDayPlan(DietDay day, String heading, Locale locale) {
    final text = StringBuffer(heading);
    for (final meal in day.meals) {
      text.write('\n\n${tr(meal.name, locale)}');
      for (final item in meal.items) {
        text.write('\n• ${mealItemDisplayName(item, locale)}');
        for (final ingredient in item.ingredients) {
          text.write(
            '\n  - ${tr(ingredient.name, locale)}: '
            '${_formatGrams(ingredient.grams)} g',
          );
        }
      }
    }
    return text.toString();
  }

  Future<void> _copyPlan(List<DietDay> days, {int firstDayNumber = 1}) async {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final text = [
      for (var index = 0; index < days.length; index++)
        _formatDayPlan(days[index], l10n.dayN(firstDayNumber + index), locale),
    ].join('\n\n');
    final isFullPlan = days.length > 1;
    var message = isFullPlan ? l10n.fullPlanCopied : l10n.dayPlanCopied;
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } on PlatformException {
      message = isFullPlan ? l10n.fullPlanCopyFailed : l10n.dayPlanCopyFailed;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _selectDay(int index) {
    if (widget.isGenerating || index >= (widget.dietDays?.length ?? 0)) return;
    setState(() => _selectedDay = index);
    if (_mealsScrollController.hasClients) {
      _mealsScrollController.jumpTo(0);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _selectedDay != index) return;
      final chipContext = _dayChipKeys[index]?.currentContext;
      if (chipContext != null) {
        Scrollable.ensureVisible(chipContext, alignment: 0.5);
      }
    });
  }

  void _jumpToPendingMeal(List<DietDay> days, ({int day, int meal}) pending) {
    _selectDay(pending.day);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          widget.isGenerating ||
          !identical(widget.dietDays, days) ||
          _selectedDay != pending.day) {
        return;
      }
      final mealContext = _mealCardKeys[pending.meal]?.currentContext;
      if (mealContext != null) {
        Scrollable.ensureVisible(mealContext);
      }
    });
  }

  Future<void> _showPlanSearch(List<DietDay> days) async {
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => _PlanSearchDialog(days: days),
    );
    if (mounted && selected != null) _selectDay(selected);
  }

  Future<void> _showPlanOverview(
    List<DietDay> days,
    MealPlanConfig? config,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final selected = await showDialog<int>(
      context: context,
      builder: (context) {
        final heading = Theme.of(context).textTheme.titleSmall;
        return AlertDialog(
          title: Text(l10n.planOverview),
          scrollable: true,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.planDailyAverage, style: heading),
              const SizedBox(height: 8),
              _MacroSummary(days: days, config: config),
              for (var index = 0; index < days.length; index++) ...[
                const Divider(height: 24),
                Semantics(
                  button: true,
                  selected: index == _selectedDay,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => Navigator.pop(context, index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.dayN(index + 1),
                                  style: index == _selectedDay
                                      ? heading?.copyWith(
                                          color: AppColors.primaryLight,
                                        )
                                      : heading,
                                ),
                              ),
                              const Icon(Icons.chevron_right, size: 18),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _MacroSummary(days: [days[index]]),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _copyPlan(days);
              },
              icon: const Icon(Icons.copy_outlined, size: 18),
              label: Text(l10n.copyFullPlan),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).closeButtonLabel),
            ),
          ],
        );
      },
    );
    if (mounted && selected != null) _selectDay(selected);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (widget.isGenerating) {
      return _buildLoadingState();
    }

    if (widget.dietDays == null || widget.dietDays!.isEmpty) {
      return _buildEmptyState();
    }

    final days = widget.dietDays!;
    if (_selectedDay >= days.length) {
      _selectedDay = 0;
    }
    final currentDay = days[_selectedDay];
    final config = widget.planConfig;
    final pending = _firstPendingMeal(days);
    final showPending =
        pending != null &&
        (_completedMeals.isNotEmpty || pending.day != _selectedDay);

    return Column(
      children: [
        if (widget.errorMessage != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              widget.errorMessage!,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        // Day selector
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 56,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: List.generate(days.length, (index) {
                      final isSelected = index == _selectedDay;
                      final isDayCompleted = _isDayCompleted(
                        index,
                        days[index],
                      );
                      return Padding(
                        key: _dayChipKeys.putIfAbsent(index, GlobalKey.new),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 8,
                        ),
                        child: GestureDetector(
                          onTap: () => _selectDay(index),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : isDayCompleted
                                    ? AppColors.secondary.withValues(alpha: 0.5)
                                    : AppColors.surfaceLight,
                              ),
                            ),
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isDayCompleted) ...[
                                    Icon(
                                      Icons.check_circle,
                                      size: 14,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.secondary,
                                    ),
                                    const SizedBox(width: 5),
                                  ],
                                  Text(
                                    l10n.dayN(index + 1),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
            if (showPending)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 132),
                  child: TextButton(
                    onPressed: () => _jumpToPendingMeal(days, pending),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      textStyle: const TextStyle(fontSize: 13, height: 1.1),
                    ),
                    child: Text(
                      l10n.nextPendingMeal,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
          ],
        ),

        // Macros resumen del día
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.surfaceLight),
          ),
          child: _MacroSummary(days: [currentDay], config: config),
        ),

        // Meals
        Expanded(
          child: SingleChildScrollView(
            controller: _mealsScrollController,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: List.generate(currentDay.meals.length + 1, (index) {
                if (index == 0) {
                  var completedCount = 0;
                  var consumedCalories = 0;
                  var consumedProtein = 0.0;
                  var consumedCarbs = 0.0;
                  var consumedFat = 0.0;
                  for (var i = 0; i < currentDay.meals.length; i++) {
                    if (_isMealCompleted(_selectedDay, i)) {
                      final meal = currentDay.meals[i];
                      completedCount++;
                      consumedCalories += meal.totalCalories;
                      consumedProtein += meal.totalProtein;
                      consumedCarbs += meal.totalCarbs;
                      consumedFat += meal.totalFat;
                    }
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 8,
                          children: [
                            if (days.length > 1)
                              TextButton.icon(
                                onPressed: () =>
                                    _showPlanOverview(days, config),
                                icon: const Icon(Icons.bar_chart, size: 18),
                                label: Text(l10n.planOverview),
                              ),
                            TextButton.icon(
                              onPressed: () => _showPlanSearch(days),
                              icon: const Icon(Icons.search, size: 18),
                              label: Text(l10n.searchPlan),
                            ),
                            if (widget.onRegenerateDay != null)
                              TextButton.icon(
                                onPressed: () =>
                                    widget.onRegenerateDay!(_selectedDay),
                                icon: const Icon(Icons.autorenew, size: 18),
                                label: Text(l10n.regenerateDay),
                              ),
                            TextButton.icon(
                              onPressed: () => _copyPlan([
                                currentDay,
                              ], firstDayNumber: _selectedDay + 1),
                              icon: const Icon(Icons.copy_outlined, size: 18),
                              label: Text(l10n.copyDayPlan),
                            ),
                          ],
                        ),
                      ),
                      if (completedCount > 0)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _DayCompletionBar(
                            completedCount: completedCount,
                            day: currentDay,
                            consumedCalories: consumedCalories,
                            consumedProtein: consumedProtein,
                            consumedCarbs: consumedCarbs,
                            consumedFat: consumedFat,
                          ),
                        ),
                    ],
                  );
                }
                final mealIndex = index - 1;
                final onRegenerateMeal = widget.onRegenerateMeal;
                return _MealCard(
                  key: _mealCardKeys.putIfAbsent(mealIndex, GlobalKey.new),
                  meal: currentDay.meals[mealIndex],
                  isCompleted: _isMealCompleted(_selectedDay, mealIndex),
                  onToggleCompleted: () =>
                      _toggleMealCompleted(_selectedDay, mealIndex),
                  onSwap: onRegenerateMeal == null
                      ? null
                      : () => onRegenerateMeal(_selectedDay, mealIndex),
                );
              }),
            ),
          ),
        ),

        // Action buttons
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 72),
                        child: OutlinedButton(
                          onPressed: widget.onRegenerate,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.settings_outlined, size: 20),
                              const SizedBox(height: 4),
                              Text(
                                l10n.restartFlow,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                l10n.restartFlowDesc,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 72),
                        child: OutlinedButton(
                          onPressed: widget.onNewDiet,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.refresh, size: 20),
                              const SizedBox(height: 4),
                              Text(
                                l10n.regenerate,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                l10n.regenerateDesc,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                // En la web y en escritorio no hay anuncios.
                if (AdService.adsSupported) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.adNotice,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: widget.onGoToShoppingList,
                    icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                    label: Text(
                      l10n.shoppingButton,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingState() {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  color: AppColors.accent,
                  strokeWidth: 3,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            widget.loadingMessage ?? l10n.generatingDiet,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.analyzingPreferences,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.errorMessage ?? l10n.noResults,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: widget.onRegenerate,
              child: Text(l10n.restartFlow),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatGrams(double grams) =>
    grams.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');

// ─── Reusable widgets ───────────────────────────────────────────

class _PlanSearchDialog extends StatefulWidget {
  final List<DietDay> days;

  const _PlanSearchDialog({required this.days});

  @override
  State<_PlanSearchDialog> createState() => _PlanSearchDialogState();
}

class _PlanSearchDialogState extends State<_PlanSearchDialog> {
  String _query = '';

  List<(int, String, String)> _findMatches(Locale locale) {
    if (_query.isEmpty) return [];
    bool matches(String name) => normalizeFoodSearch(name).contains(_query);
    return [
      for (final (dayIndex, day) in widget.days.indexed)
        for (final meal in day.meals)
          for (final item in meal.items)
            if (matches(mealItemDisplayName(item, locale)) ||
                item.ingredients.any((i) => matches(tr(i.name, locale))))
              (
                dayIndex,
                tr(meal.name, locale),
                mealItemDisplayName(item, locale),
              ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final results = _findMatches(Localizations.localeOf(context));
    return AlertDialog(
      title: Text(l10n.searchPlan),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: l10n.searchPlanHint,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (value) =>
                  setState(() => _query = normalizeFoodSearch(value.trim())),
            ),
            if (_query.isNotEmpty) ...[
              const SizedBox(height: 12),
              if (results.isEmpty) Text(l10n.searchPlanNoResults),
              for (final (dayIndex, meal, item) in results)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item),
                  subtitle: Text('${l10n.dayN(dayIndex + 1)} · $meal'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(context, dayIndex),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    );
  }
}

class _MacroSummary extends StatelessWidget {
  final List<DietDay> days;
  final MealPlanConfig? config;

  const _MacroSummary({required this.days, this.config});

  int _average(num Function(DietDay) total) {
    return (days.fold<num>(0, (sum, day) => sum + total(day)) / days.length)
        .round();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final badge in [
          _MacroBadge(
            label: l10n.caloriesLabel,
            value: _average((day) => day.totalCalories),
            target: config?.targetCalories,
            unit: 'kcal',
            color: AppColors.primary,
          ),
          _MacroBadge(
            label: l10n.proteinLabel,
            value: _average((day) => day.totalProtein),
            target: config?.targetProtein.round(),
            unit: 'g',
            color: AppColors.secondary,
          ),
          _MacroBadge(
            label: l10n.carbsLabel,
            value: _average((day) => day.totalCarbs),
            target: config?.targetCarbs.round(),
            unit: 'g',
            color: AppColors.primaryLight,
          ),
          _MacroBadge(
            label: l10n.fatLabel,
            value: _average((day) => day.totalFat),
            target: config?.targetFat.round(),
            unit: 'g',
            color: AppColors.warning,
          ),
        ])
          Expanded(child: badge),
      ],
    );
  }
}

class _MacroBadge extends StatelessWidget {
  final String label;
  final int value;
  final int? target;
  final String unit;
  final Color color;

  const _MacroBadge({
    required this.label,
    required this.value,
    required this.target,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final targetValue = target;
    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$value',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          unit,
          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
        ),
        if (targetValue != null) ...[
          const SizedBox(height: 4),
          Text(
            AppLocalizations.of(context)!.dailyMacroTarget(targetValue),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _DayCompletionBar extends StatelessWidget {
  final int completedCount;
  final DietDay day;
  final int consumedCalories;
  final double consumedProtein;
  final double consumedCarbs;
  final double consumedFat;

  const _DayCompletionBar({
    required this.completedCount,
    required this.day,
    required this.consumedCalories,
    required this.consumedProtein,
    required this.consumedCarbs,
    required this.consumedFat,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final totalCount = day.meals.length;
    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;
    final isComplete = completedCount == totalCount && totalCount > 0;
    const detailStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isComplete
              ? AppColors.secondary.withValues(alpha: 0.4)
              : AppColors.surfaceLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 2,
            children: [
              Text(
                l10n.mealsCompletedProgress(completedCount, totalCount),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isComplete
                      ? AppColors.secondary
                      : AppColors.textPrimary,
                ),
              ),
              Text(
                l10n.consumedCaloriesProgress(
                  consumedCalories,
                  day.totalCalories,
                ),
                style: detailStyle,
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.surfaceLight,
              valueColor: AlwaysStoppedAnimation(
                isComplete ? AppColors.success : AppColors.secondary,
              ),
              minHeight: 5,
            ),
          ),
          const SizedBox(height: 8),
          Text(l10n.consumedMacrosTitle, style: detailStyle),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              for (final (label, consumed, total) in [
                (l10n.proteinLabel, consumedProtein, day.totalProtein),
                (l10n.carbsLabel, consumedCarbs, day.totalCarbs),
                (l10n.fatLabel, consumedFat, day.totalFat),
              ])
                Text(
                  l10n.consumedMacroProgress(
                    label,
                    consumed.round(),
                    total.round(),
                  ),
                  style: detailStyle,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MealCard extends StatelessWidget {
  final Meal meal;
  final bool isCompleted;
  final VoidCallback? onToggleCompleted;
  final VoidCallback? onSwap;

  const _MealCard({
    super.key,
    required this.meal,
    this.isCompleted = false,
    this.onToggleCompleted,
    this.onSwap,
  });

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final l10n = AppLocalizations.of(context)!;
    // Fat initial in the user's language: "F" (Fat) or "G" (Grasa).
    final fatShort = l10n.fatLabel.substring(0, 1);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCompleted
            ? AppColors.secondary.withValues(alpha: 0.06)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCompleted
              ? AppColors.secondary.withValues(alpha: 0.4)
              : AppColors.surfaceLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (onToggleCompleted != null)
                Semantics(
                  checked: isCompleted,
                  child: IconButton(
                    onPressed: onToggleCompleted,
                    icon: Icon(
                      isCompleted
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: 22,
                    ),
                    tooltip: isCompleted
                        ? l10n.unmarkMealCompleted
                        : l10n.markMealCompleted,
                    color: isCompleted
                        ? AppColors.secondary
                        : AppColors.textMuted,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.only(right: 6),
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                ),
              Expanded(
                child: Text(
                  tr(meal.name, locale),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isCompleted
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    decoration:
                        isCompleted ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              Text(
                '${meal.totalCalories} kcal',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              if (onSwap != null)
                IconButton(
                  onPressed: onSwap,
                  icon: const Icon(Icons.swap_horiz, size: 20),
                  tooltip: l10n.swapMeal,
                  color: AppColors.textSecondary,
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 10),
          ...meal.items.map(
            (item) => item.ingredients.isEmpty
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            trMealItem(item.name, locale),
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          'P:${item.protein.round()} C:${item.carbs.round()} $fatShort:${item.fat.round()}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  )
                : _DishDetails(item: item),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _MiniMacro('P', meal.totalProtein, AppColors.secondary),
              const SizedBox(width: 8),
              _MiniMacro('C', meal.totalCarbs, AppColors.primaryLight),
              const SizedBox(width: 8),
              _MiniMacro(fatShort, meal.totalFat, AppColors.warning),
            ],
          ),
        ],
      ),
    );
  }
}

/// A recipe from the catalog: name, scaled ingredients and preparation.
class _DishDetails extends StatefulWidget {
  final MealItem item;
  const _DishDetails({required this.item});

  @override
  State<_DishDetails> createState() => _DishDetailsState();
}

class _DishDetailsState extends State<_DishDetails> {
  int _cookingMultiplier = 1;

  String _cookingQuantity(MealIngredient ingredient) =>
      '${_formatGrams(ingredient.grams * _cookingMultiplier)} g';

  Future<void> _copyRecipe(Locale locale, String? preparation) async {
    final l10n = AppLocalizations.of(context)!;
    final item = widget.item;
    final text = [
      mealItemDisplayName(item, locale),
      '',
      for (final ingredient in item.ingredients)
        '• ${tr(ingredient.name, locale)}: ${_cookingQuantity(ingredient)}',
      '',
      l10n.ingredientWeightsNote,
      if (preparation != null && preparation.trim().isNotEmpty) ...[
        '',
        preparation,
      ],
    ].join('\n');
    var message = l10n.recipeCopied;
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } on PlatformException {
      message = l10n.recipeCopyFailed;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void didUpdateWidget(covariant _DishDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item != widget.item) _cookingMultiplier = 1;
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final locale = Localizations.localeOf(context);
    final l10n = AppLocalizations.of(context)!;
    final preparation = locale.languageCode == 'en'
        ? item.preparationEn
        : item.preparation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          mealItemDisplayName(item, locale),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        // The meal card paints its own background, so the tile needs a
        // Material of its own for the tap ripple to show.
        Material(
          type: MaterialType.transparency,
          child: ExpansionTile(
            key: ValueKey('${item.recipeId}-${item.servings}'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 12),
            title: Text(
              l10n.ingredientsAndPreparation,
              style: const TextStyle(fontSize: 13, color: AppColors.secondary),
            ),
            children: [
              DropdownButton<int>(
                value: _cookingMultiplier,
                isExpanded: true,
                itemHeight: null,
                items: [
                  for (var multiplier = 1; multiplier <= 4; multiplier++)
                    DropdownMenuItem(
                      value: multiplier,
                      child: Text(l10n.recipeCookingMultiplier(multiplier)),
                    ),
                ],
                onChanged: (multiplier) {
                  if (multiplier != null) {
                    setState(() => _cookingMultiplier = multiplier);
                  }
                },
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  l10n.recipeCookingAmountNote,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _copyRecipe(locale, preparation),
                icon: const Icon(Icons.copy_outlined, size: 18),
                label: Text(l10n.copyRecipe),
              ),
              const SizedBox(height: 8),
              ...item.ingredients.map(
                (ingredient) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr(ingredient.name, locale),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Text(
                        _cookingQuantity(ingredient),
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.ingredientWeightsNote,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
              if (preparation != null) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    preparation,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniMacro extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _MiniMacro(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$label: ${value.round()}g',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
