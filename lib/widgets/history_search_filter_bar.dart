import 'package:flutter/material.dart';
import 'package:bitelens/l10n/app_locale.dart';

enum HistoryDateFilter {
  all('전체'),
  today('오늘'),
  week('7일'),
  month('30일');

  const HistoryDateFilter(this.label);
  final String label;
}

class HistorySearchFilterBar extends StatelessWidget {
  final TextEditingController controller;
  final String searchQuery;
  final HistoryDateFilter dateFilter;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<HistoryDateFilter> onDateFilterChanged;

  const HistorySearchFilterBar({
    super.key,
    required this.controller,
    required this.searchQuery,
    required this.dateFilter,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onDateFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
            ),
            child: Row(
              children: [
                const SizedBox(width: 12),
                const Icon(Icons.search, color: Colors.white38, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: onSearchChanged,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    cursorColor: Colors.deepOrange,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: context.tr('음식 이름 검색'),
                      hintStyle: const TextStyle(
                        color: Colors.white24,
                        fontSize: 14,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                if (searchQuery.isNotEmpty)
                  IconButton(
                    onPressed: onClearSearch,
                    tooltip: context.tr('검색어 지우기'),
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white38,
                      size: 16,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: HistoryDateFilter.values.map((filter) {
              final selected = filter == dateFilter;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Semantics(
                  button: true,
                  selected: selected,
                  label: '${context.tr('기간 필터')} ${context.tr(filter.label)}',
                  child: GestureDetector(
                    onTap: () => onDateFilterChanged(filter),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: selected
                              ? Colors.deepOrange
                              : Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: selected
                                ? Colors.deepOrange
                                : Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Text(
                          context.tr(filter.label),
                          style: TextStyle(
                            color: selected ? Colors.white : Colors.white54,
                            fontSize: 12,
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
        ],
      ),
    );
  }
}
