import 'package:flutter/material.dart';
import 'package:bitelens/l10n/app_locale.dart';
import 'package:bitelens/widgets/profile_components.dart';

class ProfileMetabolismSummary extends StatelessWidget {
  final double bmi;
  final double bmr;
  final double tdee;

  const ProfileMetabolismSummary({
    super.key,
    required this.bmi,
    required this.bmr,
    required this.tdee,
  });

  String _bmiLabel(double value) {
    if (value < 18.5) return '저체중';
    if (value < 23.0) return '정상';
    if (value < 25.0) return '과체중';
    return '비만';
  }

  Color _bmiColor(double value) {
    if (value < 18.5) return Colors.blue.shade300;
    if (value < 23.0) return Colors.green.shade400;
    if (value < 25.0) return Colors.orange.shade300;
    return Colors.red.shade400;
  }

  @override
  Widget build(BuildContext context) {
    final bmiColor = _bmiColor(bmi);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileSectionHeader(title: context.tr('분석 결과')),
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
              const Text(
                'BMI',
                style: TextStyle(
                  color: Colors.white30,
                  fontSize: 11,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    bmi.toStringAsFixed(1),
                    style: TextStyle(
                      color: bmiColor,
                      fontSize: 40,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: bmiColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        context.tr(_bmiLabel(bmi)),
                        style: TextStyle(
                          color: bmiColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              BmiGaugeBar(bmi: bmi),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: ['저체중', '정상', '과체중', '비만'].map((label) {
                  return Text(
                    context.tr(label),
                    style: const TextStyle(color: Colors.white24, fontSize: 10),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ProfileMetricCard(
                label: context.tr('기초대사량'),
                sublabel: 'BMR',
                value: bmr.toStringAsFixed(0),
                unit: 'kcal',
                icon: Icons.favorite_border,
                color: Colors.white70,
                tooltip: context.tr(
                  '아무것도 하지 않아도\n심장 박동, 호흡, 체온 유지 등\n생명 활동에 소비되는 최소 칼로리예요.\n\n해리스-베네딕트 공식으로 계산되며\n성별·나이·키·몸무게를 기반으로 합니다.',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ProfileMetricCard(
                label: context.tr('일일 권장칼로리'),
                sublabel: 'TDEE',
                value: tdee.toStringAsFixed(0),
                unit: 'kcal',
                icon: Icons.local_fire_department_outlined,
                color: Colors.deepOrange,
                tooltip: context.tr(
                  '하루 동안 실제로 소비하는\n총 칼로리예요.\n\nBMR × 활동량 계수로 산출되며\n이 수치가 음식 분석 시\n칼로리 기준선으로 사용됩니다.',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            context.tr('* 해리스-베네딕트 공식 기반 추정치입니다. 개인차가 있을 수 있어요.'),
            style: const TextStyle(
              color: Colors.white24,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
