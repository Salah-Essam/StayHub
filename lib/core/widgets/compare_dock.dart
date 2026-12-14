import 'package:flutter/material.dart';
import 'package:stayhub/core/theme/app_colors.dart';

class CompareDockItem {
  final int id;
  final String title;
  final String image;

  const CompareDockItem({
    required this.id,
    required this.title,
    required this.image,
  });
}

class CompareDock extends StatelessWidget {
  final List<CompareDockItem> items;
  final int maxItems;
  final bool isAr;
  final ValueChanged<int> onRemove;
  final VoidCallback onClear;
  final VoidCallback onCompareNow;

  const CompareDock({
    super.key,
    required this.items,
    this.maxItems = 3,
    required this.isAr,
    required this.onRemove,
    required this.onClear,
    required this.onCompareNow,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final canCompare = items.length >= 2;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.navyDark,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.navyDark.withOpacity(0.45),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          ...List.generate(maxItems, (index) {
            if (index < items.length) {
              final item = items[index];
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        item.image,
                        width: 48,
                        height: 44,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 48,
                          height: 44,
                          color: Colors.white24,
                          child: const Icon(
                            Icons.home,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => onRemove(item.id),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.35),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            return Container(
              width: 48,
              height: 44,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white24,
                  style: BorderStyle.solid,
                ),
              ),
              alignment: Alignment.center,
              child: const Text(
                '+',
                style: TextStyle(
                  color: Colors.white38,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          }),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${isAr ? 'مقارنة العقارات' : 'Compare'} (${items.length}/$maxItems)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  canCompare
                      ? (isAr ? 'جاهز للمقارنة' : 'Ready to compare')
                      : (isAr
                            ? 'أضف عقارًا آخر على الأقل'
                            : 'Add at least one more'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white60, fontSize: 10),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onClear,
            tooltip: isAr ? 'مسح الكل' : 'Clear all',
            icon: const Icon(
              Icons.delete_outline,
              color: Colors.white70,
              size: 20,
            ),
          ),
          const SizedBox(width: 4),
          ElevatedButton(
            onPressed: canCompare ? onCompareNow : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.terracotta,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.white24,
              disabledForegroundColor: Colors.white54,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              isAr ? 'قارن الآن' : 'Compare',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
