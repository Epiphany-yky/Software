import 'package:flutter/material.dart';

class MonthSelector extends StatelessWidget {
  final int year;
  final int month;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const MonthSelector({
    super.key,
    required this.year,
    required this.month,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: onPrev,
            icon: Icon(Icons.chevron_left_rounded, color: cs.onSurface),
            style: IconButton.styleFrom(
              backgroundColor: cs.surfaceContainerHighest.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(width: 24),
          Text(
            '$year年${month}月',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: cs.onSurface),
          ),
          const SizedBox(width: 24),
          IconButton(
            onPressed: onNext,
            icon: Icon(Icons.chevron_right_rounded, color: cs.onSurface),
            style: IconButton.styleFrom(
              backgroundColor: cs.surfaceContainerHighest.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}
