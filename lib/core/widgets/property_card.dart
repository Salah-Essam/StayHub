import 'package:flutter/material.dart';
import 'package:stayhub/core/theme/app_colors.dart';

import 'status_badge.dart';

class PropertyCardData {
  final int id;
  final String title;
  final String place;
  final String price;
  final bool monthly;
  final String image;
  final StayHubBadgeType badgeType;
  final String badgeLabel;
  final String forRentLabel;
  final int beds;
  final int baths;
  final int area;
  final String bedsLabel;
  final String bathsLabel;
  final String areaUnit;
  final String compareLabel;
  final String comparedLabel;

  const PropertyCardData({
    required this.id,
    required this.title,
    required this.place,
    required this.price,
    required this.monthly,
    required this.image,
    required this.badgeType,
    required this.badgeLabel,
    required this.forRentLabel,
    required this.beds,
    required this.baths,
    required this.area,
    required this.bedsLabel,
    required this.bathsLabel,
    required this.areaUnit,
    required this.compareLabel,
    required this.comparedLabel,
  });
}

class PropertyCard extends StatelessWidget {
  final PropertyCardData data;
  final bool isSaved;
  final bool isCompared;
  final String perMonthLabel;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;
  final VoidCallback onToggleCompare;

  const PropertyCard({
    super.key,
    required this.data,
    required this.isSaved,
    required this.isCompared,
    required this.perMonthLabel,
    required this.onTap,
    required this.onToggleSave,
    required this.onToggleCompare,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE9E6DE)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF192734).withOpacity(0.06),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SizedBox(
                  height: 215,
                  width: double.infinity,
                  child: Image.network(
                    data.image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.beigeSurface,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.apartment_rounded,
                        size: 46,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 14,
                  left: 14,
                  right: 14,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge(
                            type: data.badgeType,
                            label: data.badgeLabel,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.navyPrimary.withOpacity(0.9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              data.forRentLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Material(
                        color: Colors.white.withOpacity(0.95),
                        shape: const CircleBorder(),
                        elevation: 2,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onToggleSave,
                          child: SizedBox(
                            width: 38,
                            height: 38,
                            child: Icon(
                              isSaved
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 19,
                              color: isSaved
                                  ? AppColors.terracotta
                                  : AppColors.textSlate,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            text: data.price,
                            style: const TextStyle(
                              color: AppColors.navyPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                            children: [
                              if (data.monthly)
                                TextSpan(
                                  text: ' $perMonthLabel',
                                  style: const TextStyle(
                                    color: Color(0xFF818A94),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: onToggleCompare,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isCompared
                                ? AppColors.successBg
                                : const Color(0xFFF1EFEA),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isCompared
                                    ? Icons.check_rounded
                                    : Icons.add_rounded,
                                size: 13,
                                color: isCompared
                                    ? AppColors.successGreen
                                    : const Color(0xFF52606D),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isCompared
                                    ? data.comparedLabel
                                    : data.compareLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isCompared
                                      ? AppColors.successGreen
                                      : const Color(0xFF52606D),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    data.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSlate,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: Color(0xFF7B858F),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          data.place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF7B858F),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFFECE9E2)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.bed_outlined,
                        size: 17,
                        color: Color(0xFF64717D),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${data.beds} ${data.bedsLabel}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64717D),
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Icon(
                        Icons.bathtub_outlined,
                        size: 17,
                        color: Color(0xFF64717D),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${data.baths} ${data.bathsLabel}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64717D),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${data.area} ${data.areaUnit}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64717D),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
