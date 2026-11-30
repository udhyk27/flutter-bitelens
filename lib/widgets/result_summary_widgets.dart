import "package:flutter/material.dart";
import "package:bitelens/l10n/app_locale.dart";
import "package:bitelens/models/food_analysis.dart";
import "package:bitelens/widgets/analysis_edit_sheet.dart";

class AnalysisErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const AnalysisErrorCard({
    super.key,
    super.key,
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF181312),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.deepOrange.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: Colors.deepOrange, size: 19),
              SizedBox(width: 8),
              Text(
                context.tr('분석을 완료하지 못했어요'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 13,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 44,
            child: OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(context.tr('다시 분석')),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(
                  color: Colors.deepOrange.withValues(alpha: 0.7),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 결과 핵심 요약 ───────────────────────────────────────────────────

class ResultHeroSummary extends StatelessWidget {
  final FoodAnalysis analysis;
  final double? tdee;
  final String meal;

  const ResultHeroSummary({
    super.key,
    super.key,
    required this.analysis,
    required this.tdee,
    required this.meal,
  });

  @override
  Widget build(BuildContext context) {
    final calories = analysis.calories;
    final double? ratio = calories != null && tdee != null && tdee! > 0
        ? calories / tdee!
        : null;
    final double clampedRatio = (ratio ?? 0.0).clamp(0.0, 1.0);

    Color barColor;
    String comment;
    if (ratio == null) {
      barColor = Colors.white24;
      comment = context.tr('칼로리 정보를 파싱할 수 없었어요');
    } else if (ratio < 0.2) {
      barColor = Colors.green.shade400;
      comment = context.tr('가벼운 식사예요 👍');
    } else if (ratio < 0.4) {
      barColor = Colors.green.shade300;
      comment = context.tr('적당한 한 끼네요');
    } else if (ratio < 0.6) {
      barColor = Colors.orange.shade300;
      comment = context.tr('하루 권장량의 절반 이상이에요');
    } else {
      barColor = Colors.red.shade300;
      comment = context.tr('칼로리가 꽤 높은 편이에요');
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF17120F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.deepOrange.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.restaurant_outlined,
                color: mealColorFor(meal),
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                context.tr(meal),
                style: TextStyle(
                  color: mealColorFor(meal),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                context.tr('분석 결과'),
                style: const TextStyle(
                  color: Colors.white30,
                  fontSize: 11,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            analysis.foodName ?? context.tr('음식'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),

          const SizedBox(height: 18),

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                calories?.toString() ?? '-',
                style: TextStyle(
                  color: barColor,
                  fontSize: 42,
                  fontWeight: FontWeight.w800,
                  height: 0.95,
                ),
              ),
              const SizedBox(width: 7),
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text(
                  'kcal',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (tdee != null) ...[
                const Spacer(),
                Container(width: 1, height: 34, color: Colors.white12),
                const SizedBox(width: 14),
                Padding(
                  padding: const EdgeInsets.only(bottom: 1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        context.tr('일일 권장칼로리'),
                        style: const TextStyle(
                          color: Colors.white30,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${tdee!.toStringAsFixed(0)} kcal',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),

          if (tdee != null) ...[
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Stack(
                children: [
                  Container(
                    height: 6,
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                  FractionallySizedBox(
                    widthFactor: clampedRatio,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOut,
                      height: 6,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Text(
                  ratio != null ? '${(ratio * 100).toStringAsFixed(0)}%' : '-',
                  style: TextStyle(
                    color: barColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  ' ${context.tr('일일 권장칼로리')}',
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
                const Spacer(),
                Text(comment, style: TextStyle(color: barColor, fontSize: 12)),
              ],
            ),
          ] else ...[
            const SizedBox(height: 10),
            Text(comment, style: TextStyle(color: barColor, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

class AnalysisNoteCard extends StatelessWidget {
  final String note;
  const AnalysisNoteCard({super.key, required this.note});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('분석 결과'),
            style: const TextStyle(
              color: Colors.white30,
              fontSize: 11,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            note,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 13,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
