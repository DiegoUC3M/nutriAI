import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';

class StepDaysSelection extends StatelessWidget {
  static const _minDays = 1;
  static const _maxDays = 30;

  final int days;
  final ValueChanged<int> onDaysChanged;

  const StepDaysSelection({
    super.key,
    required this.days,
    required this.onDaysChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.howManyDays,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.daysSubtitle,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 48),

          // Número central grande
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.outlined(
                icon: const Icon(Icons.remove),
                color: AppColors.primary,
                tooltip: l10n.removePlanDay,
                onPressed: days > _minDays
                    ? () => onDaysChanged(days - 1)
                    : null,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: 0.08),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      width: 3,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$days',
                        style: const TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        l10n.daysUnit(days),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                icon: const Icon(Icons.add),
                color: AppColors.primary,
                tooltip: l10n.addPlanDay,
                onPressed: days < _maxDays
                    ? () => onDaysChanged(days + 1)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 40),

          // Slider
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.surfaceLight,
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withValues(alpha: 0.15),
              trackHeight: 6,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
            ),
            child: Slider(
              value: days.toDouble(),
              min: _minDays.toDouble(),
              max: _maxDays.toDouble(),
              divisions: _maxDays - _minDays,
              semanticFormatterCallback: (v) => l10n.nDays(v.round()),
              onChanged: (v) => onDaysChanged(v.round()),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.oneDay,
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              Text(
                l10n.thirtyDays,
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 40),

          // Quick select buttons
          Center(
            child: Text(
              l10n.quickAccess,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              _QuickDayButton(
                label: l10n.nDays(7),
                isSelected: days == 7,
                onTap: () => onDaysChanged(7),
              ),
              _QuickDayButton(
                label: l10n.nDays(14),
                isSelected: days == 14,
                onTap: () => onDaysChanged(14),
              ),
              _QuickDayButton(
                label: l10n.nDays(21),
                isSelected: days == 21,
                onTap: () => onDaysChanged(21),
              ),
              _QuickDayButton(
                label: l10n.nDays(_maxDays),
                isSelected: days == _maxDays,
                onTap: () => onDaysChanged(_maxDays),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickDayButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _QuickDayButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.15)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.surfaceLight,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
