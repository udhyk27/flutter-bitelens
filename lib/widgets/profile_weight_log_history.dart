import 'package:flutter/material.dart';
import 'package:bitelens/l10n/app_locale.dart';
import 'package:bitelens/widgets/profile_components.dart';

class ProfileWeightLogHistory extends StatelessWidget {
  final List<Map<String, dynamic>> logs;
  final ValueChanged<int> onDelete;

  const ProfileWeightLogHistory({
    super.key,
    required this.logs,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 32),
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Column(
          children: [
            const Icon(Icons.show_chart, color: Colors.white12, size: 32),
            const SizedBox(height: 10),
            Text(
              context.tr('기록을 추가하면 추이 그래프가 표시됩니다'),
              style: const TextStyle(color: Colors.white24, fontSize: 12),
            ),
          ],
        ),
      );
    }

    final recentLogs = logs.reversed.take(10).toList();
    return Column(
      children: [
        Container(
          width: double.infinity,
          height: 140,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          decoration: BoxDecoration(
            color: const Color(0xFF111111),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: ProfileWeightChart(logs: logs),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF111111),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              children: recentLogs.asMap().entries.map((entry) {
                final index = entry.key;
                final row = entry.value;
                final weight = (row['weight'] as num).toDouble();
                final date = DateTime.parse(row['logged_at'] as String);
                final dateLabel = '${date.month}/${date.day}';
                final timeLabel =
                    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
                final previousWeight = index + 1 < recentLogs.length
                    ? (recentLogs[index + 1]['weight'] as num).toDouble()
                    : null;
                final difference = previousWeight == null
                    ? null
                    : weight - previousWeight;

                return Dismissible(
                  key: Key('weight_${row['id']}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    color: Colors.red.shade900.withValues(alpha: 0.5),
                    child: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                      size: 20,
                    ),
                  ),
                  onDismissed: (_) => onDelete(row['id'] as int),
                  child: Column(
                    children: [
                      if (index > 0)
                        Container(
                          margin: const EdgeInsets.only(left: 54),
                          height: 0.5,
                          color: Colors.white.withValues(alpha: 0.05),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 38,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    dateLabel,
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    timeLabel,
                                    style: const TextStyle(
                                      color: Colors.white24,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${weight.toStringAsFixed(1)} kg',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (difference != null)
                              Text(
                                difference > 0
                                    ? '+${difference.toStringAsFixed(1)}'
                                    : difference.toStringAsFixed(1),
                                style: TextStyle(
                                  color: difference > 0
                                      ? Colors.red.shade300
                                      : Colors.green.shade400,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            const Spacer(),
                            const Icon(
                              Icons.chevron_left,
                              color: Colors.white12,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}
