import 'package:flutter/material.dart';
import 'package:stayhub/core/theme/app_colors.dart';

enum StayHubBadgeType { verified, ai, review, rejected, neutral }

class StatusBadge extends StatelessWidget {
  final StayHubBadgeType type;
  final String label;

  const StatusBadge({super.key, required this.type, required this.label});

  @override
  Widget build(BuildContext context) {
    if (type == StayHubBadgeType.ai) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          gradient: AppColors.aiGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.purpleAiStart.withOpacity(0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_awesome, size: 13, color: Colors.white),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    late final Color bgColor;
    late final Color fgColor;
    late final IconData icon;

    switch (type) {
      case StayHubBadgeType.verified:
        bgColor = AppColors.successBg;
        fgColor = AppColors.successGreen;
        icon = Icons.check_circle_rounded;
        break;
      case StayHubBadgeType.review:
        bgColor = AppColors.warningBg;
        fgColor = AppColors.warningAmber;
        icon = Icons.schedule_rounded;
        break;
      case StayHubBadgeType.rejected:
        bgColor = AppColors.dangerBg;
        fgColor = AppColors.dangerRed;
        icon = Icons.cancel_rounded;
        break;
      case StayHubBadgeType.neutral:
        bgColor = const Color(0xFFF0EEE9);
        fgColor = const Color(0xFF586572);
        icon = Icons.info_outline_rounded;
        break;
      case StayHubBadgeType.ai:
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fgColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: fgColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
