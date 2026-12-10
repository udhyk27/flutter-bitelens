import 'package:flutter/material.dart';
import 'package:bitelens/l10n/app_locale.dart';
import 'package:bitelens/widgets/profile_components.dart';

class ProfileMacroGoals extends StatelessWidget {
  final List<String> presets;
  final String selectedPreset;
  final double? carbs;
  final double? protein;
  final double? fat;
  final ValueChanged<String> onPresetSelected;

  const ProfileMacroGoals({
    super.key,
    required this.presets,
    required this.selectedPreset,
    required this.carbs,
    required this.protein,
    required this.fat,
    required this.onPresetSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileSectionHeader(title: context.tr('매크로 목표')),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF111111),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('목표 비율'),
                style: const TextStyle(
                  color: Colors.white30,
                  fontSize: 11,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: presets.map((preset) {
                  final selected = preset == selectedPreset;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => onPresetSelected(preset),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? Colors.deepOrange
                                : Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected
                                  ? Colors.deepOrange
                                  : Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              context.tr(preset),
                              style: TextStyle(
                                color: selected ? Colors.white : Colors.white54,
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: MacroGoalColumn(
                      label: context.tr('탄수화물'),
                      grams: carbs,
                      color: Colors.blue.shade300,
                    ),
                  ),
                  Expanded(
                    child: MacroGoalColumn(
                      label: context.tr('단백질'),
                      grams: protein,
                      color: Colors.green.shade400,
                    ),
                  ),
                  Expanded(
                    child: MacroGoalColumn(
                      label: context.tr('지방'),
                      grams: fat,
                      color: Colors.orange.shade300,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                context.tr('TDEE와 선택한 비율로 계산된 하루 목표량이에요'),
                style: const TextStyle(
                  color: Colors.white24,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
