import "package:flutter/material.dart";
import "package:bitelens/l10n/app_locale.dart";

// ─── 위젯들 ───────────────────────────────────────────────────────────

class HomeScanFrame extends StatelessWidget {
  final double size;

  const HomeScanFrame({super.key, required this.size});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _FramePainter()),
  );
}

class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 32.0;
    const r = 12.0;

    canvas.drawLine(Offset(r, 0), Offset(len, 0), paint);
    canvas.drawLine(Offset(0, r), Offset(0, len), paint);
    canvas.drawArc(
      const Rect.fromLTWH(0, 0, r * 2, r * 2),
      3.14,
      1.57,
      false,
      paint,
    );

    canvas.drawLine(
      Offset(size.width - len, 0),
      Offset(size.width - r, 0),
      paint,
    );
    canvas.drawLine(Offset(size.width, r), Offset(size.width, len), paint);
    canvas.drawArc(
      Rect.fromLTWH(size.width - r * 2, 0, r * 2, r * 2),
      4.71,
      1.57,
      false,
      paint,
    );

    canvas.drawLine(
      Offset(0, size.height - len),
      Offset(0, size.height - r),
      paint,
    );
    canvas.drawLine(Offset(r, size.height), Offset(len, size.height), paint);
    canvas.drawArc(
      Rect.fromLTWH(0, size.height - r * 2, r * 2, r * 2),
      1.57,
      1.57,
      false,
      paint,
    );

    canvas.drawLine(
      Offset(size.width, size.height - len),
      Offset(size.width, size.height - r),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - len, size.height),
      Offset(size.width - r, size.height),
      paint,
    );
    canvas.drawArc(
      Rect.fromLTWH(size.width - r * 2, size.height - r * 2, r * 2, r * 2),
      0,
      1.57,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class HomeGalleryButton extends StatelessWidget {
  final VoidCallback onTap;
  const HomeGalleryButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.tr('갤러리에서 사진 선택'),
      child: Tooltip(
        message: context.tr('갤러리에서 사진 선택'),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24, width: 1.5),
              color: Colors.white10,
            ),
            child: const Icon(
              Icons.photo_library_outlined,
              color: Colors.white70,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}

class HomeShutterButton extends StatelessWidget {
  final VoidCallback onTap;
  const HomeShutterButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.tr('음식 사진 촬영'),
      child: Tooltip(
        message: context.tr('음식 사진 촬영'),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              color: Colors.transparent,
            ),
            child: Center(
              child: Container(
                width: 62,
                height: 62,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── 오늘 칼로리 요약 배너 ────────────────────────────────────────────

class HomeTodayCalBanner extends StatelessWidget {
  final int todayCalories;
  final double? tdee;
  final double carbs, protein, fat;
  final double? carbGoal, proteinGoal, fatGoal;
  const HomeTodayCalBanner({
    super.key,
    required this.todayCalories,
    this.tdee,
    this.carbs = 0,
    this.protein = 0,
    this.fat = 0,
    this.carbGoal,
    this.proteinGoal,
    this.fatGoal,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = (tdee != null && tdee! > 0)
        ? (todayCalories / tdee!).clamp(0.0, 1.0)
        : null;
    final remaining = tdee != null ? (tdee! - todayCalories).round() : null;
    final isOver = remaining != null && remaining < 0;

    final Color barColor = ratio == null
        ? Colors.white38
        : ratio < 0.5
        ? Colors.green.shade400
        : ratio < 0.85
        ? Colors.orange.shade300
        : Colors.red.shade300;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_fire_department_outlined,
                color: Colors.deepOrange,
                size: 13,
              ),
              const SizedBox(width: 5),
              Text(
                context.tr('오늘'),
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              if (ratio != null) ...[
                Text(
                  '${(ratio * 100).toInt()}%',
                  style: TextStyle(
                    color: barColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                tdee != null
                    ? '$todayCalories / ${tdee!.toStringAsFixed(0)} kcal'
                    : '$todayCalories kcal',
                style: TextStyle(
                  color: barColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (ratio != null) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: Stack(
                children: [
                  Container(
                    height: 4,
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                  FractionallySizedBox(
                    widthFactor: ratio,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Text(
              isOver
                  ? '${(-remaining)} kcal ${context.tr('초과')}'
                  : '$remaining kcal ${context.tr('남음')}',
              style: TextStyle(
                color: isOver ? Colors.red.shade300 : Colors.white38,
                fontSize: 10,
              ),
            ),
          ],
          if (carbGoal != null && proteinGoal != null && fatGoal != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MacroMini(
                    label: context.tr('탄'),
                    value: carbs,
                    goal: carbGoal!,
                    color: Colors.blue.shade300,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MacroMini(
                    label: context.tr('단'),
                    value: protein,
                    goal: proteinGoal!,
                    color: Colors.green.shade400,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MacroMini(
                    label: context.tr('지'),
                    value: fat,
                    goal: fatGoal!,
                    color: Colors.orange.shade300,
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

// ─── 매크로 미니 진행바 ───────────────────────────────────────────────

class _MacroMini extends StatelessWidget {
  final String label;
  final double value;
  final double goal;
  final Color color;
  const _MacroMini({
    required this.label,
    required this.value,
    required this.goal,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = goal > 0 ? (value / goal).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              '${value.round()}/${goal.round()}g',
              style: const TextStyle(color: Colors.white38, fontSize: 9),
            ),
          ],
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: Stack(
            children: [
              Container(height: 3, color: Colors.white.withValues(alpha: 0.1)),
              FractionallySizedBox(
                widthFactor: ratio,
                child: Container(height: 3, color: color),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── 카메라 권한 거부 안내 ─────────────────────────────────────────────

class CameraPermissionDeniedView extends StatelessWidget {
  final VoidCallback onOpenSettings;
  const CameraPermissionDeniedView({super.key, required this.onOpenSettings});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.no_photography_outlined,
                color: Colors.white30,
                size: 36,
              ),
            ),
            const SizedBox(height: 28),
            Text(
              context.tr('카메라 권한이 필요해요'),
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              context.tr('음식 사진을 분석하려면\n카메라 접근 권한이 필요합니다.\n설정에서 권한을 허용해주세요.'),
              style: TextStyle(
                color: Colors.white38,
                fontSize: 14,
                height: 1.7,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 36),
            GestureDetector(
              onTap: onOpenSettings,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.deepOrange,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  context.tr('설정으로 이동'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              context.tr('설정 → 개인 정보 보호 → 카메라'),
              style: TextStyle(color: Colors.white24, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeDrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  const HomeDrawerItem({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      leading: Icon(icon, color: Colors.white54, size: 22),
      title: Text(
        label,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
