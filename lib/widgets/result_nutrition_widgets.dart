import "package:flutter/material.dart";
import "package:bitelens/l10n/app_locale.dart";
import "package:bitelens/models/food_analysis.dart";

class ResultPortionSelector extends StatelessWidget {
  final double selected;
  final ValueChanged<double> onChanged;
  const ResultPortionSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  static const List<double> _options = [0.5, 1.0, 1.5, 2.0, 3.0];

  static String _num(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  String _label(double v) => '×${_num(v)}';

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.restaurant_outlined,
                color: Colors.deepOrange,
                size: 15,
              ),
              const SizedBox(width: 8),
              Text(
                context.tr('먹은 양'),
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              Text(
                selected == 1.0
                    ? context.tr('1인분 기준')
                    : '${_num(selected)} ${context.tr('인분')}',
                style: const TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: _options.map((v) {
              final isSel = v == selected;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: () => onChanged(v),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isSel
                            ? Colors.deepOrange
                            : Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSel
                              ? Colors.deepOrange
                              : Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          _label(v),
                          style: TextStyle(
                            color: isSel ? Colors.white : Colors.white54,
                            fontSize: 13,
                            fontWeight: isSel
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
        ],
      ),
    );
  }
}

class ResultNutritionCard extends StatelessWidget {
  final FoodAnalysis analysis;
  const ResultNutritionCard({super.key, required this.analysis});

  @override
  Widget build(BuildContext context) {
    final carbsStr = analysis.carbsText ?? '-';
    final proteinStr = analysis.proteinText ?? '-';
    final fatStr = analysis.fatText ?? '-';
    final sodiumStr = analysis.sodiumText;
    final fiberStr = analysis.fiberText;

    final carbs = analysis.carbs ?? 0;
    final protein = analysis.protein ?? 0;
    final fat = analysis.fat ?? 0;
    final total = carbs + protein + fat;

    if (carbsStr == '-' && proteinStr == '-' && fatStr == '-') {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('영양소'),
            style: const TextStyle(
              color: Colors.white30,
              fontSize: 11,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 14),

          if (total > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 6,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    return Row(
                      children: [
                        Container(
                          width: total > 0 ? carbs / total * w : 0,
                          color: Colors.blue.shade300,
                        ),
                        Container(
                          width: total > 0 ? protein / total * w : 0,
                          color: Colors.green.shade400,
                        ),
                        Container(
                          width: total > 0 ? fat / total * w : 0,
                          color: Colors.orange.shade300,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                _NutritionLegend(
                  color: Colors.blue.shade300,
                  label:
                      '${context.tr('탄')} ${(carbs / total * 100).toStringAsFixed(0)}%',
                ),
                const SizedBox(width: 12),
                _NutritionLegend(
                  color: Colors.green.shade400,
                  label:
                      '${context.tr('단')} ${(protein / total * 100).toStringAsFixed(0)}%',
                ),
                const SizedBox(width: 12),
                _NutritionLegend(
                  color: Colors.orange.shade300,
                  label:
                      '${context.tr('지')} ${(fat / total * 100).toStringAsFixed(0)}%',
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],

          Row(
            children: [
              Expanded(
                child: _NutritionMacroColumn(
                  label: context.tr('탄수화물'),
                  value: carbsStr,
                  color: Colors.blue.shade300,
                ),
              ),
              Expanded(
                child: _NutritionMacroColumn(
                  label: context.tr('단백질'),
                  value: proteinStr,
                  color: Colors.green.shade400,
                ),
              ),
              Expanded(
                child: _NutritionMacroColumn(
                  label: context.tr('지방'),
                  value: fatStr,
                  color: Colors.orange.shade300,
                ),
              ),
            ],
          ),

          if (sodiumStr != null || fiberStr != null) ...[
            const SizedBox(height: 12),
            Container(height: 0.5, color: Colors.white.withValues(alpha: 0.06)),
            const SizedBox(height: 12),
            Row(
              children: [
                if (sodiumStr != null)
                  Expanded(
                    child: _NutritionMacroColumn(
                      label: context.tr('나트륨'),
                      value: sodiumStr,
                      color: Colors.yellow.shade600,
                    ),
                  ),
                if (fiberStr != null)
                  Expanded(
                    child: _NutritionMacroColumn(
                      label: context.tr('식이섬유'),
                      value: fiberStr,
                      color: Colors.teal.shade300,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _NutritionLegend extends StatelessWidget {
  final Color color;
  final String label;
  const _NutritionLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10)),
    ],
  );
}

class _NutritionMacroColumn extends StatelessWidget {
  final String label, value;
  final Color color;
  const _NutritionMacroColumn({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: Colors.white30,
          fontSize: 10,
          letterSpacing: 0.5,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}
