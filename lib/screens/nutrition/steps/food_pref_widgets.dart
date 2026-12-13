import 'package:flutter/material.dart';
import '../../../data/food_database.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/translations.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/food_search.dart';

/// Shared widgets used across the food preference steps.

class SectionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget child;

  const SectionCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class CategoryCard extends StatelessWidget {
  final String emoji;
  final String title;
  final List<String> items;
  final Set<String> selected;
  final Color selectedColor;
  final ValueChanged<Set<String>> onChanged;

  const CategoryCard({
    super.key,
    required this.emoji,
    required this.title,
    required this.items,
    required this.selected,
    required this.selectedColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final count = items.where((i) => selected.contains(i)).length;
    final locale = Localizations.localeOf(context);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              if (count > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: selectedColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selectedColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((item) {
              final isSelected = selected.contains(item);
              return GestureDetector(
                onTap: () {
                  if (isSelected) {
                    selected.remove(item);
                  } else {
                    selected.add(item);
                  }
                  onChanged(selected);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? selectedColor.withValues(alpha: 0.15)
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected ? selectedColor : AppColors.surfaceLight,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Text(
                    tr(item, locale),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? selectedColor : AppColors.textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class FoodPreferencePicker extends StatefulWidget {
  const FoodPreferencePicker({
    super.key,
    required this.allergies,
    required this.allergyExceptions,
    required this.excludedFoods,
    required this.selected,
    required this.selectedColor,
    required this.onChanged,
  });

  final Set<String> allergies;
  final Set<String> allergyExceptions;
  final Set<String> excludedFoods;
  final Set<String> selected;
  final Color selectedColor;
  final ValueChanged<Set<String>> onChanged;

  @override
  State<FoodPreferencePicker> createState() => _FoodPreferencePickerState();
}

class _FoodPreferencePickerState extends State<FoodPreferencePicker> {
  final _expandedGroups = <String>{};
  final _searchController = TextEditingController();
  bool _showOnlySelected = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final query = normalizeFoodSearch(_searchController.text.trim());
    final isSearching = query.isNotEmpty;
    final showMatchingFoods = isSearching || _showOnlySelected;
    // Every food the allergies allow: dishes use most of them, and the
    // planner adds a favorite without a dish as a loose food.
    final groups = filteredFoodGroups(widget.allergies, widget.allergyExceptions)
        .map((group) => FoodGroup(
              emoji: group.emoji,
              title: group.title,
              foods: group.foods.where((food) {
                return !widget.excludedFoods.contains(food) &&
                    (!_showOnlySelected || widget.selected.contains(food)) &&
                    (!isSearching ||
                        normalizeFoodSearch(tr(food, locale)).contains(query));
              }).toList(),
            ))
        .where((group) => group.foods.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: l10n.foodSearchLabel,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: l10n.clearFoodSearch,
                    onPressed: () => setState(_searchController.clear),
                    icon: const Icon(Icons.clear),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilterChip(
            label: Text(l10n.showOnlySelectedFoods),
            selected: _showOnlySelected,
            onSelected: (selected) =>
                setState(() => _showOnlySelected = selected),
          ),
        ),
        const SizedBox(height: 8),
        if (showMatchingFoods && groups.isEmpty)
          Semantics(
            liveRegion: true,
            child: Text(
              isSearching ? l10n.foodSearchNoResults : l10n.noSelectedFoods,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        for (final group in groups) ...[
          _ExpandableCategoryCard(
            emoji: group.emoji,
            title: tr(group.title, locale),
            items: group.foods,
            selected: widget.selected,
            isExpanded: showMatchingFoods ||
                _expandedGroups.contains(group.title),
            selectedColor: widget.selectedColor,
            onExpand: showMatchingFoods
                ? null
                : () => setState(() {
                    if (!_expandedGroups.remove(group.title)) {
                      _expandedGroups.add(group.title);
                    }
                  }),
            onChanged: widget.onChanged,
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _ExpandableCategoryCard extends StatelessWidget {
  final String emoji;
  final String title;
  final List<String> items;
  final Set<String> selected;
  final bool isExpanded;
  final VoidCallback? onExpand;
  final ValueChanged<Set<String>> onChanged;
  final Color selectedColor;

  const _ExpandableCategoryCard({
    required this.emoji,
    required this.title,
    required this.items,
    required this.selected,
    required this.isExpanded,
    required this.onExpand,
    required this.onChanged,
    required this.selectedColor,
  });

  @override
  Widget build(BuildContext context) {
    final count = items.where((i) => selected.contains(i)).length;
    final locale = Localizations.localeOf(context);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: count > 0
              ? selectedColor.withValues(alpha: 0.3)
              : AppColors.cardBorder.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: onExpand,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (count > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: selectedColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: selectedColor,
                        ),
                      ),
                    ),
                  if (onExpand != null)
                    Icon(
                      isExpanded ? Icons.expand_less : Icons.expand_more,
                      color: AppColors.textMuted,
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: items.map((item) {
                  final isSelected = selected.contains(item);
                  return GestureDetector(
                    onTap: () {
                      if (isSelected) {
                        selected.remove(item);
                      } else {
                        selected.add(item);
                      }
                      onChanged(selected);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? selectedColor.withValues(alpha: 0.12)
                            : AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected
                              ? selectedColor
                              : AppColors.surfaceLight,
                        ),
                      ),
                      child: Text(
                        tr(item, locale),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: isSelected ? selectedColor : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
