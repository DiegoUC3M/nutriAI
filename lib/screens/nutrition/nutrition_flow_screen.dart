import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/recipe_database.dart';
import '../../models/diet_plan.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/translations.dart';
import '../../services/ad_service.dart';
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

class NutritionFlowScreen extends StatefulWidget {
  final ValueChanged<List<DietDay>?>? onDietChanged;
  final VoidCallback? onGoToShoppingList;

  const NutritionFlowScreen({
    super.key,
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
  int _age = 25;
  double _weight = 70;
  double _height = 170;
  String _activityLevel = 'moderate';

  @override
  void initState() {
    super.initState();
    final result = MacroCalculator.calculate(
      sex: _sex,
      weightKg: _weight,
      heightCm: _height,
      age: _age,
      activityLevel: _activityLevel,
      goal: _goal,
    );
    _protein = result.protein;
    _carbs = result.carbs;
    _fat = result.fat;
    _loadSavedDiet();
  }

  Future<void> _loadSavedDiet() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('saved_diet');
    if (json == null) return;
    try {
      final saved = jsonDecode(json);
      final list = saved is List ? saved : saved['days'] as List;
      final savedConfig = saved is Map && saved['config'] != null
          ? MealPlanConfig.fromJson(
              Map<String, dynamic>.from(saved['config'] as Map),
            )
          : null;
      final days = list
          .map((d) => DietDay.fromJson(d as Map<String, dynamic>))
          .toList();
      if (!mounted || days.isEmpty) return;
      setState(() {
        _dietResult = days;
        _currentStep = 6;
        _canRegenerate = savedConfig != null;
        if (savedConfig != null) {
          _protein = savedConfig.targetProtein;
          _carbs = savedConfig.targetCarbs;
          _fat = savedConfig.targetFat;
          _days = savedConfig.days;
          _mealsPerDay = savedConfig.mealsPerDay;
          _varietyLevel = savedConfig.varietyLevel;
          _favoritesFoods.addAll(savedConfig.favorites);
          _allergies.addAll(savedConfig.allergies);
          _allergyExceptions.addAll(savedConfig.allergyExceptions);
          _dislikedFoods.addAll(savedConfig.disliked);
          // Preserve the exact saved targets when regenerating a loaded plan.
          _autoMacros = false;
        }
      });
      widget.onDietChanged?.call(_dietResult);
    } catch (e) {
      debugPrint('Error loading saved diet: $e');
    }
  }

  Future<void> _saveDiet(List<DietDay>? diet) async {
    final prefs = await SharedPreferences.getInstance();
    if (diet == null) {
      await prefs.remove('saved_diet');
    } else {
      await prefs.setString(
        'saved_diet',
        jsonEncode({
          'schemaVersion': 2,
          'config': _planConfig().toJson(),
          'days': diet.map((d) => d.toJson()).toList(),
        }),
      );
    }
  }

  void _recalculateAutoMacros() {
    if (!_autoMacros) return;
    final result = MacroCalculator.calculate(
      sex: _sex,
      weightKg: _weight,
      heightCm: _height,
      age: _age,
      activityLevel: _activityLevel,
      goal: _goal,
    );
    setState(() {
      _protein = result.protein;
      _carbs = result.carbs;
      _fat = result.fat;
    });
  }

  // Días
  int _days = 7;

  // Configuración del plan
  int _mealsPerDay = 5;
  String _varietyLevel = 'medium';

  // Resultado
  List<DietDay>? _dietResult;
  bool _isGenerating = false;
  String? _loadingMessage;
  String? _generationError;
  bool _canRegenerate = true;

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      if (_currentStep == 0) {
        // Leaving allergies → remove stale favorites/disliked
        final allowed = recipeFoodGroups(
          _allergies,
          _allergyExceptions,
        ).expand((g) => g.foods).toSet();
        _favoritesFoods.retainWhere(allowed.contains);
        _dislikedFoods.retainWhere(allowed.contains);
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
    setState(() {
      _currentStep = 6;
      _isGenerating = true;
      _dietResult = null;
      _loadingMessage = null;
      _generationError = null;
      _canRegenerate = true;
    });
    _generateDiet();
  }

  MealPlanConfig _planConfig() => MealPlanConfig(
    targetProtein: _protein,
    targetCarbs: _carbs,
    targetFat: _fat,
    days: _days,
    mealsPerDay: _mealsPerDay,
    varietyLevel: _varietyLevel,
    favorites: _favoritesFoods,
    allergies: _allergies,
    allergyExceptions: _allergyExceptions,
    disliked: _dislikedFoods,
  );

  void _checkPoolAndGenerate() {
    final missing = MealPlanner.missingMealSlots(_planConfig());
    if (missing.isEmpty) {
      _startGeneration();
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.noCompatibleRecipes),
        content: Text(
          l10n.noCompatibleRecipesFor(
            missing.map((name) => tr(name, locale)).join(', '),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.goBack),
          ),
        ],
      ),
    );
  }

  void _restartFlow() {
    if (!mounted) return;
    _saveDiet(null);
    widget.onDietChanged?.call(null);
    _pageController.dispose();
    _pageController = PageController();
    setState(() {
      _dietResult = null;
      _isGenerating = false;
      _loadingMessage = null;
      _generationError = null;
      _canRegenerate = true;
      _currentStep = 0;
    });
  }

  void _generateDiet() {
    setState(() {
      _isGenerating = true;
      _generationError = null;
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;

      try {
        final result = MealPlanner.generate(_planConfig());

        if (!mounted) return;
        setState(() {
          _dietResult = result;
          _isGenerating = false;
        });
        widget.onDietChanged?.call(_dietResult);
        _saveDiet(_dietResult);
      } catch (e) {
        if (!mounted) return;
        debugPrint('Error generating diet: $e');
        setState(() {
          _isGenerating = false;
          _generationError = e is NoCompatibleRecipesException
              ? AppLocalizations.of(context)!.noCompatibleRecipesFor(
                  e.mealSlots
                      .map((name) => tr(name, Localizations.localeOf(context)))
                      .join(', '),
                )
              : AppLocalizations.of(context)!.dietGenerationFailed;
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
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        leading: _currentStep > 0 && _currentStep < 6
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
                        onAllergiesChanged: (v) => setState(() {}),
                        onAllergyExceptionsChanged: (v) => setState(() {}),
                      ),
                      StepFavorites(
                        favorites: _favoritesFoods,
                        allergies: _allergies,
                        allergyExceptions: _allergyExceptions,
                        excludedFoods: _dislikedFoods,
                        onFavoritesChanged: (v) => setState(() {}),
                      ),
                      StepDisliked(
                        disliked: _dislikedFoods,
                        allergies: _allergies,
                        allergyExceptions: _allergyExceptions,
                        excludedFoods: _favoritesFoods,
                        onDislikedChanged: (v) => setState(() {}),
                      ),
                      StepMacrosConfig(
                        autoMacros: _autoMacros,
                        protein: _protein,
                        carbs: _carbs,
                        fat: _fat,
                        goal: _goal,
                        sex: _sex,
                        age: _age,
                        weight: _weight,
                        height: _height,
                        activityLevel: _activityLevel,
                        onAutoMacrosChanged: (v) {
                          _autoMacros = v;
                          if (v) {
                            _recalculateAutoMacros();
                          } else {
                            setState(() {});
                          }
                        },
                        onProteinChanged: (v) => setState(() => _protein = v),
                        onCarbsChanged: (v) => setState(() => _carbs = v),
                        onFatChanged: (v) => setState(() => _fat = v),
                        onGoalChanged: (v) {
                          _goal = v;
                          _recalculateAutoMacros();
                        },
                        onSexChanged: (v) {
                          _sex = v;
                          _recalculateAutoMacros();
                        },
                        onAgeChanged: (v) {
                          _age = v;
                          _recalculateAutoMacros();
                        },
                        onWeightChanged: (v) {
                          _weight = v;
                          _recalculateAutoMacros();
                        },
                        onHeightChanged: (v) {
                          _height = v;
                          _recalculateAutoMacros();
                        },
                        onActivityChanged: (v) {
                          _activityLevel = v;
                          _recalculateAutoMacros();
                        },
                      ),
                      StepDaysSelection(
                        days: _days,
                        onDaysChanged: (v) => setState(() => _days = v),
                      ),
                      StepPlanConfig(
                        mealsPerDay: _mealsPerDay,
                        varietyLevel: _varietyLevel,
                        onMealsPerDayChanged: (v) =>
                            setState(() => _mealsPerDay = v),
                        onVarietyChanged: (v) =>
                            setState(() => _varietyLevel = v),
                      ),
                    ],
                  )
                : StepDietResult(
                    dietDays: _dietResult,
                    isGenerating: _isGenerating,
                    loadingMessage: _loadingMessage,
                    errorMessage: _generationError,
                    onRegenerate: () {
                      AdService.instance.showInterstitial(
                        onDismissed: _restartFlow,
                      );
                    },
                    onNewDiet: () {
                      if (!_canRegenerate) {
                        _restartFlow();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.reviewSavedPreferences)),
                        );
                        return;
                      }
                      setState(() {
                        _isGenerating = true;
                        _loadingMessage = null;
                        _generationError = null;
                      });
                      AdService.instance.showInterstitial(
                        onDismissed: _generateDiet,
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
                          onPressed: _nextStep,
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
