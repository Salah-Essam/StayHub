import 'package:flutter/material.dart';
import 'package:stayhub/core/theme/app_colors.dart';

class StayHubLogo extends StatelessWidget {
  final bool light;
  final double size;

  const StayHubLogo({super.key, this.light = false, this.size = 21});

  @override
  Widget build(BuildContext context) {
    final boxBg = light ? Colors.white : AppColors.navyPrimary;
    final boxFg = light ? AppColors.navyPrimary : Colors.white;
    final wordColor = light ? Colors.white : AppColors.navyPrimary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size + 15,
          height: size + 15,
          decoration: BoxDecoration(
            color: boxBg,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.home_rounded, color: boxFg, size: size - 2),
        ),
        const SizedBox(width: 10),
        RichText(
          text: TextSpan(
            text: 'StayHub',
            style: TextStyle(
              color: wordColor,
              fontSize: size,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
            ),
            children: const [
              TextSpan(
                text: '.',
                style: TextStyle(color: AppColors.terracotta),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
