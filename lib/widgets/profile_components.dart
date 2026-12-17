import "package:flutter/material.dart";
import "package:bitelens/l10n/app_locale.dart";

// ─── 몸무게 라인 차트 ──────────────────────────────────────────────────

class ProfileWeightChart extends StatelessWidget {
  final List<Map<String, dynamic>> logs;
  const ProfileWeightChart({super.key, required this.logs});

  @override
  Widget build(BuildContext context) {
    if (logs.length < 2) {
      return Center(
        child: Text(
          context.tr('2개 이상 기록 시 그래프가 표시됩니다'),
          style: TextStyle(color: Colors.white24, fontSize: 12),
        ),
      );
    }
    final weights = logs.map((e) => (e['weight'] as num).toDouble()).toList();
    final minW = weights.reduce((a, b) => a < b ? a : b) - 1;
    final maxW = weights.reduce((a, b) => a > b ? a : b) + 1;
    return CustomPaint(
      painter: _ChartPainter(weights: weights, minW: minW, range: maxW - minW),
      size: Size.infinite,
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<double> weights;
  final double minW;
  final double range;
  const _ChartPainter({
    required this.weights,
    required this.minW,
    required this.range,
  });

  Offset _toOffset(int i, Size size) {
    final x = weights.length == 1
        ? size.width / 2
        : i / (weights.length - 1) * size.width;
    final y = range == 0
        ? size.height / 2
        : size.height - ((weights[i] - minW) / range * size.height);
    return Offset(x, y.clamp(4.0, size.height - 4.0));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (weights.length < 2) return;

    // 채우기
    final fillPath = Path()..moveTo(0, size.height);
    for (int i = 0; i < weights.length; i++) {
      final o = _toOffset(i, size);
      fillPath.lineTo(o.dx, o.dy);
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.deepOrange.withValues(alpha: 0.3),
            Colors.deepOrange.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.fill,
    );

    // 라인
    final linePath = Path();
    for (int i = 0; i < weights.length; i++) {
      final o = _toOffset(i, size);
      if (i == 0) {
        linePath.moveTo(o.dx, o.dy);
      } else {
        linePath.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = Colors.deepOrange
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 점
    for (int i = 0; i < weights.length; i++) {
      final o = _toOffset(i, size);
      canvas.drawCircle(o, 4, Paint()..color = const Color(0xFF111111));
      canvas.drawCircle(o, 3, Paint()..color = Colors.deepOrange);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ─── 공통 위젯 ────────────────────────────────────────────────────────

class ProfileSectionHeader extends StatelessWidget {
  final String title;
  const ProfileSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4),
    child: Text(
      title.toUpperCase(),
      style: const TextStyle(
        color: Colors.white30,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 2,
      ),
    ),
  );
}

class MacroGoalColumn extends StatelessWidget {
  final String label;
  final double? grams;
  final Color color;
  const MacroGoalColumn({
    super.key,
    required this.label,
    required this.grams,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white30, fontSize: 11),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              grams != null ? grams!.toStringAsFixed(0) : '-',
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
            const SizedBox(width: 2),
            const Padding(
              padding: EdgeInsets.only(bottom: 2),
              child: Text(
                'g',
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class ProfileHairLine extends StatelessWidget {
  const ProfileHairLine({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(height: 0.5, color: Colors.white.withValues(alpha: 0.06));
}

class GenderToggle extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const GenderToggle({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: ['남성', '여성'].map((g) {
          final selected = value == g;
          return Semantics(
            button: true,
            selected: selected,
            label: context.tr(g),
            child: GestureDetector(
              onTap: () => onChanged(g),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? Colors.deepOrange : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  context.tr(g),
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.white38,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class BodyInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label, unit;
  final ValueChanged<String> onChanged;
  final String? errorText;
  const BodyInputField({
    super.key,
    required this.controller,
    required this.label,
    required this.unit,
    required this.onChanged,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white30,
            fontSize: 11,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: errorText == null
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.deepOrange.withValues(alpha: 0.8),
            ),
          ),
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            onChanged: onChanged,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                vertical: 10,
                horizontal: 8,
              ),
              border: InputBorder.none,
              hintText: unit,
              hintStyle: const TextStyle(color: Colors.white12, fontSize: 13),
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 5, left: 2),
            child: Text(
              errorText!,
              style: const TextStyle(
                color: Colors.deepOrange,
                fontSize: 10,
                height: 1.25,
              ),
            ),
          ),
      ],
    );
  }
}

class BmiGaugeBar extends StatelessWidget {
  final double bmi;
  const BmiGaugeBar({super.key, required this.bmi});

  @override
  Widget build(BuildContext context) {
    final clamped = bmi.clamp(15.0, 35.0);
    final fraction = (clamped - 15.0) / 20.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return SizedBox(
          height: 8,
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF64B5F6),
                      Color(0xFF81C784),
                      Color(0xFFFFB74D),
                      Color(0xFFE57373),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: (width * fraction - 4).clamp(0, width - 8),
                top: -1,
                child: Container(
                  width: 8,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.5),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ProfileMetricCard extends StatelessWidget {
  final String label, sublabel, value, unit, tooltip;
  final IconData icon;
  final Color color;

  const ProfileMetricCard({
    super.key,
    required this.label,
    required this.sublabel,
    required this.value,
    required this.unit,
    required this.icon,
    required this.color,
    required this.tooltip,
  });

  void _showTooltip(BuildContext outerContext) {
    // 다이얼로그 열기 전에 포커스 먼저 해제
    FocusScope.of(outerContext).unfocus();
    showDialog(
      context: outerContext,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    sublabel,
                    style: TextStyle(
                      color: color,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(color: Colors.white38, fontSize: 11),
              ),
              const SizedBox(height: 16),
              Container(height: 0.5, color: Colors.white12),
              const SizedBox(height: 16),
              Text(
                tooltip,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 13,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: () => Navigator.pop(outerContext),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      outerContext.tr('확인'),
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(
                sublabel,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  letterSpacing: 1.5,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _showTooltip(context),
                child: const Icon(
                  Icons.help_outline,
                  color: Colors.white12,
                  size: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            unit,
            style: const TextStyle(color: Colors.white24, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
