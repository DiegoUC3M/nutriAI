import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/translations.dart';
import '../../../services/ad_service.dart';
import '../../../theme/app_theme.dart';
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

  @override
  State<StepDietResult> createState() => _StepDietResultState();
}

class _StepDietResultState extends State<StepDietResult> {
  int _selectedDay = 0;

  @override
  void didUpdateWidget(covariant StepDietResult oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A freshly generated plan starts on day 1; regenerating a single day or
    // meal keeps the day the user is looking at.
    if (oldWidget.dietDays == null && widget.dietDays != null) {
      _selectedDay = 0;
    }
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

  void _showPlanOverview(List<DietDay> days, MealPlanConfig? config) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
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
                Text(l10n.dayN(index + 1), style: heading),
                const SizedBox(height: 8),
                _MacroSummary(days: [days[index]]),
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
        SizedBox(
          height: 56,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: days.length,
            itemBuilder: (context, index) {
              final isSelected = index == _selectedDay;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _selectedDay = index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.surfaceLight,
                      ),
                    ),
                    child: Center(
                      child: Text(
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
                    ),
                  ),
                ),
              );
            },
          ),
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
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: currentDay.meals.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    children: [
                      if (days.length > 1)
                        TextButton.icon(
                          onPressed: () => _showPlanOverview(days, config),
                          icon: const Icon(Icons.bar_chart, size: 18),
                          label: Text(l10n.planOverview),
                        ),
                      if (widget.onRegenerateDay != null)
                        TextButton.icon(
                          onPressed: () =>
                              widget.onRegenerateDay!(_selectedDay),
                          icon: const Icon(Icons.autorenew, size: 18),
                          label: Text(l10n.regenerateDay),
                        ),
                      TextButton.icon(
                        onPressed: () => _copyPlan(
                          [currentDay],
                          firstDayNumber: _selectedDay + 1,
                        ),
                        icon: const Icon(Icons.copy_outlined, size: 18),
                        label: Text(l10n.copyDayPlan),
                      ),
                    ],
                  ),
                );
              }
              final mealIndex = index - 1;
              final onRegenerateMeal = widget.onRegenerateMeal;
              return _MealCard(
                meal: currentDay.meals[mealIndex],
                onSwap: onRegenerateMeal == null
                    ? null
                    : () => onRegenerateMeal(_selectedDay, mealIndex),
              );
            },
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

/// Dish name in the user's language. Recipes carry their English name;
/// plans saved before 1.0.7 only have the Spanish item text.
String mealItemDisplayName(MealItem item, Locale locale) =>
    locale.languageCode == 'en' && item.nameEn != null
    ? item.nameEn!
    : trMealItem(item.name, locale);

String _formatGrams(double grams) =>
    grams.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');

// ─── Reusable widgets ───────────────────────────────────────────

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

class _MealCard extends StatelessWidget {
  final Meal meal;
  final VoidCallback? onSwap;

  const _MealCard({required this.meal, this.onSwap});

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final l10n = AppLocalizations.of(context)!;
    // Fat initial in the user's language: "F" (Fat) or "G" (Grasa).
    final fatShort = l10n.fatLabel.substring(0, 1);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(meal.name, locale),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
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
class _DishDetails extends StatelessWidget {
  final MealItem item;
  const _DishDetails({required this.item});

  @override
  Widget build(BuildContext context) {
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
                        '${_formatGrams(ingredient.grams)} g',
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
