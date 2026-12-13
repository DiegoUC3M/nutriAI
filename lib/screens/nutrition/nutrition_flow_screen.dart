import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/food_database.dart';
import '../../models/diet_plan.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/translations.dart';
import '../../services/ad_service.dart';
import '../../services/review_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/macro_calculator.dart';
import '../../utils/meal_planner.dart';
import 'steps/step_allergies.dart';
import 'steps/step_favorites.dart';
import 'steps/step_disliked.dart';
import 'steps/step_macros_config.dart';
import 'steps/step_days_selection.dart';
import 'steps/step_plan_config.dart';
import 'steps/step_diet_result.dart';
import 'steps/step_shopping_list.dart';

export '../../models/diet_plan.dart';

class NutritionFlowScreen extends StatefulWidget {
  static const preferencesPrefsKey = 'saved_preferences';

  final bool isActive;
  final ValueChanged<List<DietDay>?>? onDietChanged;
  final VoidCallback? onGoToShoppingList;

  const NutritionFlowScreen({
    super.key,
    this.isActive = true,
    this.onDietChanged,
    this.onGoToShoppingList,
  });

  @override
  State<NutritionFlowScreen> createState() => _NutritionFlowScreenState();
}

class _NutritionFlowScreenState extends State<NutritionFlowScreen> {
  PageController _pageController = PageController();
  int _currentStep = 0;
  static const int _totalSteps = 7;
  static const int _macroStep = 3;

  // Datos del flujo
  final Set<String> _favoritesFoods = {};
  final Set<String> _allergies = {};
  final Set<String> _allergyExceptions = {};
  final Set<String> _dislikedFoods = {};

  // Macros
  bool _autoMacros = true;
  late double _protein;
  late double _carbs;
  late double _fat;

  // Auto macros data
  String _goal = 'maintain';
  String _sex = 'male';
  AutoMacroInputs _autoInputs = const AutoMacroInputs();
  String _activityLevel = 'moderate';
  bool _userEditedPreferences = false;

  @override
  void initState() {
    super.initState();
    _updateAutoMacros();
    _loadSavedState();
  }

  NutritionPreferences _currentPreferences() => NutritionPreferences(
        allergies: Set.of(_allergies),
        allergyExceptions: Set.of(_allergyExceptions),
        favorites: Set.of(_favoritesFoods),
        disliked: Set.of(_dislikedFoods),
        autoMacros: _autoMacros,
        goal: _goal,
        sex: _sex,
        autoInputs: _autoInputs,
        activityLevel: _activityLevel,
        protein: _protein,
        carbs: _carbs,
        fat: _fat,
        days: _days,
        mealsPerDay: _mealsPerDay,
        varietyLevel: _varietyLevel,
      );

  void _applyPreferences(NutritionPreferences prefs) {
    _allergies
      ..clear()
      ..addAll(prefs.allergies);
    _allergyExceptions
      ..clear()
      ..addAll(prefs.allergyExceptions);
    _favoritesFoods
      ..clear()
      ..addAll(prefs.favorites);
    _dislikedFoods
      ..clear()
      ..addAll(prefs.disliked);
    _autoMacros = prefs.autoMacros;
    _goal = prefs.goal;
    _sex = prefs.sex;
    _autoInputs = prefs.autoInputs;
    _activityLevel = prefs.activityLevel;
    _protein = prefs.protein;
    _carbs = prefs.carbs;
    _fat = prefs.fat;
    _days = prefs.days;
    _mealsPerDay = prefs.mealsPerDay;
    _varietyLevel = prefs.varietyLevel;
    if (_autoMacros) {
      _updateAutoMacros();
    }
  }

  Future<void> _savePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      NutritionFlowScreen.preferencesPrefsKey,
      jsonEncode(_currentPreferences().toJson()),
    );
  }

  void _updatePreferences(VoidCallback update) {
    _userEditedPreferences = true;
    setState(update);
    _savePreferences();
  }

  Future<void> _loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();
    NutritionPreferences? savedPrefs;
    final prefsJson = prefs.getString(NutritionFlowScreen.preferencesPrefsKey);
    if (prefsJson != null) {
      try {
        savedPrefs = NutritionPreferences.fromJson(
          jsonDecode(prefsJson) as Map<String, dynamic>,
        );
      } catch (e) {
        debugPrint('Error loading saved preferences: $e');
      }
    }

    List<DietDay>? days;
    MealPlanConfig? config;
    final dietJson = prefs.getString('saved_diet');
    if (dietJson != null) {
      try {
        final saved = jsonDecode(dietJson);
        // 1.0.6 saved a bare list, the web builds of master saved
        // {'diet', 'config'} and 1.0.7 saves {'schemaVersion': 2, 'days',
        // 'config'}. All three must keep loading after an update.
        final list =
            (saved is List ? saved : saved['days'] ?? saved['diet']) as List;
        final configJson = saved is List ? null : saved['config'];
        config = configJson == null
            ? null
            : MealPlanConfig.fromJson(
                Map<String, dynamic>.from(configJson as Map),
              );
        days = list
            .map((d) => DietDay.fromJson(d as Map<String, dynamic>))
            .toList();
      } catch (e) {
        debugPrint('Error loading saved diet: $e');
      }
    }

    if (!mounted) return;
    final prefsToApply = savedPrefs ??
        (config == null ? null : NutritionPreferences.fromPlanConfig(config));
    final hasDiet = days != null && days.isNotEmpty;
    final shouldApplyPrefs = prefsToApply != null && !_userEditedPreferences;
    if (!hasDiet && !shouldApplyPrefs) return;

    setState(() {
      if (shouldApplyPrefs) {
        _applyPreferences(prefsToApply);
      }
      if (hasDiet) {
        _dietResult = days;
        _savedPlanConfig = config;
        _currentStep = 6;
      }
    });
    if (hasDiet) {
      widget.onDietChanged?.call(_dietResult);
    }
  }

  Future<void> _saveDiet(List<DietDay> diet, MealPlanConfig config) async {
    final json = jsonEncode({
      'schemaVersion': 2,
      'config': config.toJson(),
      'days': diet.map((d) => d.toJson()).toList(),
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_diet', json);
  }

  Future<void> _clearSavedDiet() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('saved_diet');
    await prefs.remove(StepShoppingList.checkedItemsPrefsKey);
    await StepDietResult.clearCompletedMeals();
  }

  /// [reviewPreferences] is set when the plan cannot be regenerated as is
  /// (saved by 1.0.6 without its settings): the user is told to check the
  /// preferences that will be used for the new plan.
  Future<void> _confirmResetPlan({bool reviewPreferences = false}) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.discardPlanTitle),
        content: Text(l10n.discardPlanMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.discardPlanAction),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    setState(() {
      _isGenerating = true;
      _dietResult = null;
      _loadingMessage = l10n.goingBackToStep1;
    });
    final hadPlanConfig = _savedPlanConfig != null;
    AdService.instance.showInterstitial(
      onDismissed: () {
        Future.delayed(const Duration(milliseconds: 800), () {
          if (!mounted) return;
          _clearSavedDiet();
          if (hadPlanConfig) {
            _savePreferences();
          }
          _pageController.dispose();
          _pageController = PageController();
          setState(() {
            _dietResult = null;
            _savedPlanConfig = null;
            _isGenerating = false;
            _currentStep = 0;
          });
          widget.onDietChanged?.call(null);
          if (reviewPreferences) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              SnackBar(content: Text(l10n.reviewSavedPreferences)),
            );
          }
        });
      },
    );
  }

  void _updateAutoMacros() {
    if (!_autoMacros) return;
    final age = _autoInputs.parsedAge;
    final weight = _autoInputs.parsedWeight;
    final height = _autoInputs.parsedHeight;
    if (age == null || weight == null || height == null) return;

    final result = MacroCalculator.calculate(
      sex: _sex,
      weightKg: weight,
      heightCm: height,
      age: age,
      activityLevel: _activityLevel,
      goal: _goal,
    );
    _protein = result.protein;
    _carbs = result.carbs;
    _fat = result.fat;
  }

  // Días
  int _days = 7;

  // Configuración del plan
  int _mealsPerDay = 5;
  String _varietyLevel = 'medium';

  // Resultado
  List<DietDay>? _dietResult;
  MealPlanConfig? _savedPlanConfig;
  bool _isGenerating = false;
  bool _isRegeneratingDay = false;
  String? _loadingMessage;
  String? _generationError;

  bool get _canContinue =>
      _currentStep != _macroStep || !_autoMacros || _autoInputs.isValid;

  void _nextStep() {
    if (!_canContinue) return;
    if (_currentStep < _totalSteps - 1) {
      if (_currentStep == 0) {
        // Leaving allergies → drop only the favorites/disliked that an
        // allergy now excludes.
        final allowed = filteredFoodGroups(_allergies, _allergyExceptions)
            .expand((g) => g.foods)
            .toSet();
        final prevFavCount = _favoritesFoods.length;
        final prevDislikedCount = _dislikedFoods.length;
        _favoritesFoods.retainWhere(allowed.contains);
        _dislikedFoods.retainWhere(allowed.contains);
        if (_favoritesFoods.length != prevFavCount ||
            _dislikedFoods.length != prevDislikedCount) {
          _savePreferences();
        }
      }
      if (_currentStep == 5) {
        // Check pool sufficiency before generating
        _checkPoolAndGenerate();
      } else {
        setState(() => _currentStep++);
        _pageController.animateToPage(
          _currentStep,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
        );
      }
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  void _startGeneration() {
    _savePreferences();
    setState(() {
      _currentStep = 6;
      _isGenerating = true;
      _dietResult = null;
      _loadingMessage = null;
      _generationError = null;
    });
    _generateDiet(_planConfig());
  }

  MealPlanConfig _planConfig() => MealPlanConfig(
        targetProtein: _protein,
        targetCarbs: _carbs,
        targetFat: _fat,
        days: _days,
        mealsPerDay: _mealsPerDay,
        varietyLevel: _varietyLevel,
        favorites: Set.of(_favoritesFoods),
        allergies: Set.of(_allergies),
        allergyExceptions: Set.of(_allergyExceptions),
        disliked: Set.of(_dislikedFoods),
      );

  /// Master's warning comes first: a macro category has no food left.
  /// "Generate anyway" generates, as in master. Otherwise 1.0.7's check
  /// tells which meals have no compatible dish; those meals can still be
  /// made of loose foods.
  Future<void> _checkPoolAndGenerate() async {
    final categories = await _confirmEmptyCategories();
    if (categories == null || !mounted) return;
    if (categories) {
      _startGeneration();
      return;
    }
    if (await _confirmMissingDishes() && mounted) _startGeneration();
  }

  /// Whether to generate when some meal has no compatible dish. Dishes are
  /// never split to fit restrictions: those meals get loose foods instead.
  Future<bool> _confirmMissingDishes() async {
    final missing = MealPlanner.missingMealSlots(_planConfig());
    if (missing.isEmpty) return true;
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final meals = missing.map((name) => tr(name, locale)).join(', ');
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.noCompatibleRecipes),
        content: Text(
          '${l10n.noCompatibleRecipesFor(meals)}\n\n'
          '${l10n.looseFoodsForMissingDishes}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.goBack),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.generateAnyway),
          ),
        ],
      ),
    );
    return proceed == true;
  }

  /// Master's warning: allergies and dislikes left a macro category with
  /// no food. The plan can still be generated, maybe unbalanced. Returns
  /// null to go back, true after "Generate anyway" and false when no
  /// category is empty.
  Future<bool?> _confirmEmptyCategories() async {
    final missing = emptyMacroCategories(
      _allergies,
      _allergyExceptions,
      _dislikedFoods,
    ).map((category) => category.name).toList();

    if (missing.isEmpty) return false;

    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final l10n = AppLocalizations.of(ctx)!;
        final localizedMissing = missing.map((key) {
          switch (key) {
            case 'protein':
              return l10n.categoryProteins;
            case 'carb':
              return l10n.categoryCarbs;
            case 'fat':
              return l10n.categoryFats;
            default:
              return key;
          }
        }).toList();
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.warning,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.categoriesWithoutFood,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.categoriesWithoutFoodDesc,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              ...localizedMissing.map(
                (cat) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.block, color: AppColors.error, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        cat,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.categoriesWithoutFoodQuestion,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                l10n.goBack,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                l10n.generateAnyway,
                style: const TextStyle(color: AppColors.warning),
              ),
            ),
          ],
        );
      },
    );
    return proceed == true ? true : null;
  }

  Future<void> _regenerateDay(int dayIndex) async {
    if (_isRegeneratingDay) return;
    final config = _savedPlanConfig;
    final currentDiet = _dietResult;
    if (config == null ||
        currentDiet == null ||
        dayIndex < 0 ||
        dayIndex >= currentDiet.length) {
      return;
    }
    _isRegeneratingDay = true;
    try {
      final previousDay = currentDiet[dayIndex];
      final recentDays = <DietDay>[
        if (dayIndex + 1 < currentDiet.length) currentDiet[dayIndex + 1],
        ...currentDiet.sublist(0, dayIndex),
      ];
      final DietDay replacement;
      try {
        replacement = MealPlanner.generateDay(
          config,
          dayNumber: previousDay.dayNumber,
          previousDay: previousDay,
          recentDays: recentDays,
        );
      } on NoCompatibleRecipesException catch (e) {
        // A plan saved by an older version can carry restrictions that no
        // recipe of the current catalog satisfies.
        final l10n = AppLocalizations.of(context)!;
        final locale = Localizations.localeOf(context);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                l10n.noCompatibleRecipesFor(
                  e.mealSlots.map((name) => tr(name, locale)).join(', '),
                ),
              ),
            ),
          );
        return;
      }
      await _replaceDay(
        currentDiet,
        dayIndex,
        replacement,
        config,
        (l10n) => l10n.dayRegenerated(previousDay.dayNumber),
      );
    } finally {
      _isRegeneratingDay = false;
    }
  }

  Future<void> _regenerateMeal(int dayIndex, int mealIndex) async {
    if (_isRegeneratingDay) return;
    final config = _savedPlanConfig;
    final currentDiet = _dietResult;
    if (config == null ||
        currentDiet == null ||
        dayIndex < 0 ||
        dayIndex >= currentDiet.length) {
      return;
    }
    final day = currentDiet[dayIndex];
    if (mealIndex < 0 || mealIndex >= day.meals.length) return;
    _isRegeneratingDay = true;
    try {
      final replacement = MealPlanner.regenerateMeal(
        config,
        day: day,
        mealIndex: mealIndex,
        recentDays: [
          for (var i = 0; i < currentDiet.length; i++)
            if (i != dayIndex) currentDiet[i],
        ],
      );
      final mealLabel =
          tr(day.meals[mealIndex].name, Localizations.localeOf(context));
      if (replacement == null) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.mealSwapUnavailable)));
        return;
      }
      await _replaceDay(
        currentDiet,
        dayIndex,
        replacement,
        config,
        (l10n) => l10n.mealRegenerated(mealLabel),
        replacedMealIndex: mealIndex,
      );
    } finally {
      _isRegeneratingDay = false;
    }
  }

  Future<void> _replaceDay(
    List<DietDay> currentDiet,
    int dayIndex,
    DietDay replacement,
    MealPlanConfig config,
    String Function(AppLocalizations l10n) message, {
    int? replacedMealIndex,
  }) async {
    final updated = List<DietDay>.of(currentDiet);
    updated[dayIndex] = replacement;
    await _saveDiet(updated, config);
    await StepShoppingList.preserveUnchangedCheckedItems(
      previousDiet: currentDiet,
      updatedDiet: updated,
    );
    await StepDietResult.preserveUnchangedCompletedMeals(
      previousDiet: currentDiet,
      updatedDiet: updated,
      replacedDayIndex: dayIndex,
      replacedMealIndex: replacedMealIndex,
    );
    if (!mounted || !identical(_dietResult, currentDiet)) return;
    setState(() {
      _dietResult = updated;
    });
    widget.onDietChanged?.call(_dietResult);
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message(l10n))));
  }

  void _generateDiet(MealPlanConfig config) {
    setState(() {
      _isGenerating = true;
      _dietResult = null;
      _generationError = null;
    });

    Future.delayed(const Duration(milliseconds: 500), () async {
      if (!mounted) return;

      try {
        final result = MealPlanner.generate(config);
        await StepDietResult.clearCompletedMeals();

        if (!mounted) return;
        setState(() {
          _dietResult = result;
          _savedPlanConfig = config;
          _isGenerating = false;
        });
        widget.onDietChanged?.call(_dietResult);
        _saveDiet(result, config);
        ReviewService.instance.onPlanGenerated();
      } catch (e) {
        if (!mounted) return;
        debugPrint('Error generating diet: $e');
        final l10n = AppLocalizations.of(context)!;
        final locale = Localizations.localeOf(context);
        setState(() {
          _isGenerating = false;
          _generationError = e is NoCompatibleRecipesException
              ? l10n.noCompatibleRecipesFor(
                  e.mealSlots.map((name) => tr(name, locale)).join(', '),
                )
              : l10n.dietGenerationFailed;
        });
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canGoBack = _currentStep > 0 && _currentStep < _totalSteps - 1;
    final handlesSystemBack = widget.isActive && canGoBack;
    return PopScope<Object?>(
      canPop: !handlesSystemBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && handlesSystemBack) _prevStep();
      },
      child: _buildScaffold(context, canGoBack: canGoBack),
    );
  }

  Widget _buildScaffold(BuildContext context, {required bool canGoBack}) {
    final l10n = AppLocalizations.of(context)!;
    final savedPlanConfig = _savedPlanConfig;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        leading: canGoBack
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _prevStep,
              )
            : null,
        actions: [
          if (_currentStep < 6)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  l10n.stepOf(_currentStep + 1, _totalSteps),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Progress bar
          if (_currentStep < 6)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (_currentStep + 1) / _totalSteps,
                  backgroundColor: AppColors.surfaceLight,
                  valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                  minHeight: 4,
                ),
              ),
            ),
          const SizedBox(height: 8),

          // Pages
          Expanded(
            child: _currentStep < 6
                ? PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      StepAllergies(
                        allergies: _allergies,
                        allergyExceptions: _allergyExceptions,
                        onAllergiesChanged: (v) => _updatePreferences(() {}),
                        onAllergyExceptionsChanged: (v) =>
                            _updatePreferences(() {}),
                      ),
                      StepFavorites(
                        favorites: _favoritesFoods,
                        allergies: _allergies,
                        allergyExceptions: _allergyExceptions,
                        excludedFoods: _dislikedFoods,
                        onFavoritesChanged: (v) => _updatePreferences(() {}),
                      ),
                      StepDisliked(
                        disliked: _dislikedFoods,
                        allergies: _allergies,
                        allergyExceptions: _allergyExceptions,
                        excludedFoods: _favoritesFoods,
                        onDislikedChanged: (v) => _updatePreferences(() {}),
                      ),
                      StepMacrosConfig(
                        autoMacros: _autoMacros,
                        protein: _protein,
                        carbs: _carbs,
                        fat: _fat,
                        goal: _goal,
                        sex: _sex,
                        autoInputs: _autoInputs,
                        activityLevel: _activityLevel,
                        onAutoMacrosChanged: (v) {
                          _updatePreferences(() {
                            _autoMacros = v;
                            if (v) {
                              _updateAutoMacros();
                            } else {
                              const protein = StepMacrosConfig.proteinRange;
                              const carbs = StepMacrosConfig.carbsRange;
                              const fat = StepMacrosConfig.fatRange;
                              _protein = _protein.clamp(protein.min, protein.max);
                              _carbs = _carbs.clamp(carbs.min, carbs.max);
                              _fat = _fat.clamp(fat.min, fat.max);
                            }
                          });
                        },
                        onProteinChanged: (v) =>
                            _updatePreferences(() => _protein = v),
                        onCarbsChanged: (v) =>
                            _updatePreferences(() => _carbs = v),
                        onFatChanged: (v) =>
                            _updatePreferences(() => _fat = v),
                        onGoalChanged: (v) => _updatePreferences(() {
                          _goal = v;
                          _updateAutoMacros();
                        }),
                        onSexChanged: (v) => _updatePreferences(() {
                          _sex = v;
                          _updateAutoMacros();
                        }),
                        onAgeChanged: (v) => _updatePreferences(() {
                          _autoInputs = _autoInputs.copyWith(age: v);
                          _updateAutoMacros();
                        }),
                        onWeightChanged: (v) => _updatePreferences(() {
                          _autoInputs = _autoInputs.copyWith(weight: v);
                          _updateAutoMacros();
                        }),
                        onHeightChanged: (v) => _updatePreferences(() {
                          _autoInputs = _autoInputs.copyWith(height: v);
                          _updateAutoMacros();
                        }),
                        onActivityChanged: (v) => _updatePreferences(() {
                          _activityLevel = v;
                          _updateAutoMacros();
                        }),
                      ),
                      StepDaysSelection(
                        days: _days,
                        onDaysChanged: (v) =>
                            _updatePreferences(() => _days = v),
                      ),
                      StepPlanConfig(
                        mealsPerDay: _mealsPerDay,
                        varietyLevel: _varietyLevel,
                        onMealsPerDayChanged: (v) =>
                            _updatePreferences(() => _mealsPerDay = v),
                        onVarietyChanged: (v) =>
                            _updatePreferences(() => _varietyLevel = v),
                      ),
                    ],
                  )
                : StepDietResult(
                    dietDays: _dietResult,
                    planConfig: savedPlanConfig,
                    isGenerating: _isGenerating,
                    loadingMessage: _loadingMessage,
                    errorMessage: _generationError,
                    onRegenerate: _confirmResetPlan,
                    onRegenerateDay:
                        savedPlanConfig == null ? null : _regenerateDay,
                    onRegenerateMeal:
                        savedPlanConfig == null ? null : _regenerateMeal,
                    onNewDiet: savedPlanConfig == null
                        ? () => _confirmResetPlan(reviewPreferences: true)
                        : () {
                      setState(() {
                        _isGenerating = true;
                        _dietResult = null;
                        _loadingMessage = null;
                        _generationError = null;
                      });
                      AdService.instance.showInterstitial(
                        onDismissed: () => _generateDiet(savedPlanConfig),
                      );
                    },
                    onGoToShoppingList: () {
                      widget.onGoToShoppingList?.call();
                    },
                  ),
          ),

          // Bottom button
          if (_currentStep < 6)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: _currentStep == 5
                      ? ElevatedButton.icon(
                          onPressed: _nextStep,
                          icon: const Icon(Icons.auto_awesome, size: 20),
                          label: Text(l10n.generateDiet),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                          ),
                        )
                      : ElevatedButton(
                          onPressed: _canContinue ? _nextStep : null,
                          child: Text(l10n.continueButton),
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Modelos de datos
@immutable
class NutritionPreferences {
  static const _validGoals = {'lose', 'maintain', 'gain'};
  static const _validSexes = {'male', 'female'};
  static const _validActivities = {
    'sedentary',
    'light',
    'moderate',
    'active',
    'very_active',
  };
  static const _validMealsPerDay = {3, 4, 5, 6};
  static const _validVarieties = {'low', 'medium', 'high'};

  final Set<String> allergies;
  final Set<String> allergyExceptions;
  final Set<String> favorites;
  final Set<String> disliked;
  final bool autoMacros;
  final String goal;
  final String sex;
  final AutoMacroInputs autoInputs;
  final String activityLevel;
  final double protein;
  final double carbs;
  final double fat;
  final int days;
  final int mealsPerDay;
  final String varietyLevel;

  const NutritionPreferences({
    required this.allergies,
    required this.allergyExceptions,
    required this.favorites,
    required this.disliked,
    required this.autoMacros,
    required this.goal,
    required this.sex,
    required this.autoInputs,
    required this.activityLevel,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.days,
    required this.mealsPerDay,
    required this.varietyLevel,
  });

  Map<String, dynamic> toJson() => {
        'allergies': allergies.toList(),
        'allergyExceptions': allergyExceptions.toList(),
        'favorites': favorites.toList(),
        'disliked': disliked.toList(),
        'autoMacros': autoMacros,
        'goal': goal,
        'sex': sex,
        'age': autoInputs.age,
        'weight': autoInputs.weight,
        'height': autoInputs.height,
        'activityLevel': activityLevel,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'days': days,
        'mealsPerDay': mealsPerDay,
        'varietyLevel': varietyLevel,
      };

  factory NutritionPreferences.fromPlanConfig(MealPlanConfig config) {
    return NutritionPreferences(
      allergies: Set.of(config.allergies),
      allergyExceptions: Set.of(config.allergyExceptions),
      favorites: Set.of(config.favorites),
      disliked: Set.of(config.disliked),
      autoMacros: false,
      goal: 'maintain',
      sex: 'male',
      autoInputs: const AutoMacroInputs(),
      activityLevel: 'moderate',
      protein: _clampMacro(
        config.targetProtein,
        StepMacrosConfig.proteinRange,
        150,
      ),
      carbs: _clampMacro(config.targetCarbs, StepMacrosConfig.carbsRange, 250),
      fat: _clampMacro(config.targetFat, StepMacrosConfig.fatRange, 70),
      days: config.days.clamp(1, 30),
      mealsPerDay: _validMealsPerDay.contains(config.mealsPerDay)
          ? config.mealsPerDay
          : 5,
      varietyLevel: _validVarieties.contains(config.varietyLevel)
          ? config.varietyLevel
          : 'medium',
    );
  }

  factory NutritionPreferences.fromJson(Map<String, dynamic> json) {
    final autoMacros = json['autoMacros'] is bool
        ? json['autoMacros'] as bool
        : true;
    final goal = json['goal'];
    final sex = json['sex'];
    final activityLevel = json['activityLevel'];
    final days = json['days'] is num ? (json['days'] as num).round() : 7;
    final mealsPerDay = json['mealsPerDay'] is num
        ? (json['mealsPerDay'] as num).round()
        : 5;
    final varietyLevel = json['varietyLevel'];
    final rawProtein = (json['protein'] as num?)?.toDouble();
    final rawCarbs = (json['carbs'] as num?)?.toDouble();
    final rawFat = (json['fat'] as num?)?.toDouble();

    return NutritionPreferences(
      allergies: _stringSet(json['allergies']),
      allergyExceptions: _stringSet(json['allergyExceptions']),
      favorites: _stringSet(json['favorites']),
      disliked: _stringSet(json['disliked']),
      autoMacros: autoMacros,
      goal: goal is String && _validGoals.contains(goal) ? goal : 'maintain',
      sex: sex is String && _validSexes.contains(sex) ? sex : 'male',
      autoInputs: AutoMacroInputs(
        age: json['age'] is String ? json['age'] as String : '25',
        weight: json['weight'] is String ? json['weight'] as String : '70',
        height: json['height'] is String ? json['height'] as String : '170',
      ),
      activityLevel:
          activityLevel is String && _validActivities.contains(activityLevel)
              ? activityLevel
              : 'moderate',
      protein: autoMacros
          ? (rawProtein != null && rawProtein.isFinite ? rawProtein : 150)
          : _clampMacro(rawProtein, StepMacrosConfig.proteinRange, 150),
      carbs: autoMacros
          ? (rawCarbs != null && rawCarbs.isFinite ? rawCarbs : 250)
          : _clampMacro(rawCarbs, StepMacrosConfig.carbsRange, 250),
      fat: autoMacros
          ? (rawFat != null && rawFat.isFinite ? rawFat : 70)
          : _clampMacro(rawFat, StepMacrosConfig.fatRange, 70),
      days: days.clamp(1, 30),
      mealsPerDay: _validMealsPerDay.contains(mealsPerDay) ? mealsPerDay : 5,
      varietyLevel:
          varietyLevel is String && _validVarieties.contains(varietyLevel)
              ? varietyLevel
              : 'medium',
    );
  }

  static Set<String> _stringSet(Object? raw) {
    if (raw is! List) return {};
    return raw.whereType<String>().toSet();
  }

  static double _clampMacro(
    double? value,
    ({double min, double max}) range,
    double fallback,
  ) {
    if (value == null || !value.isFinite) return fallback;
    return value.clamp(range.min, range.max).toDouble();
  }
}
