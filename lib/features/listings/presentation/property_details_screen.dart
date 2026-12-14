import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/features/auth/data/auth_service.dart';
import 'package:stayhub/features/booking/presentation/checkout_screen.dart';
import 'package:stayhub/features/listings/data/listings_api_service.dart';
import 'package:stayhub/features/listings/models/listing_models.dart';

class PropertyDetailsScreen extends StatefulWidget {
  final int? listingId;
  final String title;
  final String location;
  final String pricePerNight;

  const PropertyDetailsScreen({
    super.key,
    this.listingId,
    required this.title,
    required this.location,
    required this.pricePerNight,
  });

  @override
  State<PropertyDetailsScreen> createState() => _PropertyDetailsScreenState();
}

class _PropertyDetailsScreenState extends State<PropertyDetailsScreen> {
  static const Color _bgCream = Color(0xFFF8F7F3);
  static const Color _bgWarm = Color(0xFFEFECE5);
  static const Color _navy = Color(0xFF112A46);
  static const Color _navyDeep = Color(0xFF0D2238);
  static const Color _terracotta = Color(0xFFC9694B);
  static const Color _borderSoft = Color(0xFFE9E6DE);
  static const Color _mutedSlate = Color(0xFF6E7A86);

  final ListingsApiService _api = ListingsApiService();

  ListingDetailsModel? _details;
  bool _isLoading = false;
  String? _errorMessage;
  int _activePhotoIndex = 0;

  @override
  void initState() {
    super.initState();
    if (widget.listingId != null) {
      _loadDetails();
    }
  }

  Future<void> _loadDetails() async {
    final id = widget.listingId;
    if (id == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _api.getListingDetails(id);
      if (!mounted) return;
      setState(() {
        _details = res;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final tr = AppLocaleController.tr;
      String msg = AuthService.parseErrorMessage(
        e,
        fallback: tr(
          'Failed to load property details.',
          'تعذر تحميل تفاصيل العقار.',
        ),
      );
      if (e is DioException && e.response?.statusCode == 404) {
        msg = tr(
          'This listing is not available or not published yet.',
          'هذا العقار غير متاح أو لم يتم نشره بعد.',
        );
      }
      setState(() {
        _errorMessage = msg;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;
    final d = _details;

    final displayTitle = (d?.title != null && d!.title!.trim().isNotEmpty)
        ? d.title!
        : widget.title;

    final locationParts = <String>[
      if (d?.area?.name.isNotEmpty == true) d!.area!.name,
      if (d?.governorate?.name.isNotEmpty == true) d!.governorate!.name,
    ];
    final displayLocation = locationParts.isNotEmpty
        ? locationParts.join('، ')
        : widget.location;

    final nightlyText = d?.nightlyPrice != null
        ? tr(
            '${d!.currency} ${d.nightlyPrice!.toStringAsFixed(0)}',
            '${d.nightlyPrice!.toStringAsFixed(0)} ج.م',
          )
        : tr('EGP ${widget.pricePerNight}', '${widget.pricePerNight} ج.م');

    final photos = d?.photos ?? <ListingPhotoModel>[];

    return Scaffold(
      backgroundColor: _bgCream,
      appBar: AppBar(
        backgroundColor: _navyDeep,
        foregroundColor: Colors.white,
        title: Text(
          displayTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          if (widget.listingId != null)
            IconButton(
              onPressed: _isLoading ? null : _loadDetails,
              icon: const Icon(Icons.refresh_rounded),
            ),
          const LanguageToggleButton(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: _borderSoft)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Nightly Rate', 'سعر الليلة'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: _mutedSlate,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      nightlyText,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CheckoutScreen(
                        propertyTitle: displayTitle,
                        pricePerNight: d?.nightlyPrice != null
                            ? d!.nightlyPrice!.toStringAsFixed(0)
                            : widget.pricePerNight,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _terracotta,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  tr('Book Now', 'احجز الآن'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _terracotta))
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: _terracotta,
                      size: 40,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: _loadDetails,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _navy,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(tr('Retry', 'إعادة المحاولة')),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                // Photo gallery / placeholder
                Container(
                  height: 210,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: _bgWarm,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _borderSoft),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: photos.isNotEmpty
                      ? PageView.builder(
                          itemCount: photos.length,
                          onPageChanged: (idx) =>
                              setState(() => _activePhotoIndex = idx),
                          itemBuilder: (_, idx) {
                            final p = photos[idx];
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.network(
                                  p.url,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Center(
                                    child: Icon(
                                      Icons.apartment_rounded,
                                      size: 52,
                                      color: _navy,
                                    ),
                                  ),
                                ),
                                if (p.isCover)
                                  Positioned(
                                    top: 12,
                                    right: 12,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _navy.withValues(alpha: 0.85),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        tr('Cover', 'غلاف'),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.apartment_rounded,
                              size: 52,
                              color: _navy,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              tr('Property Showcase', 'معاينة العقار'),
                              style: const TextStyle(
                                color: _mutedSlate,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                ),
                if (photos.length > 1) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      photos.length,
                      (i) => Container(
                        width: _activePhotoIndex == i ? 16 : 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: _activePhotoIndex == i
                              ? _terracotta
                              : const Color(0xFFD0C9BC),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Title & Location
                Text(
                  displayTitle,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                  ),
                ),
                if (displayLocation.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 16,
                        color: _terracotta,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          displayLocation,
                          style: const TextStyle(
                            color: _mutedSlate,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                if (d != null) ...[
                  const SizedBox(height: 16),
                  // Capacity strip
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _borderSoft),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _SpecItem(
                          label: tr('Guests', 'الضيوف'),
                          value: '${d.maxGuests ?? '-'}',
                        ),
                        _SpecItem(
                          label: tr('Bedrooms', 'الغرف'),
                          value: '${d.bedrooms ?? '-'}',
                        ),
                        _SpecItem(
                          label: tr('Beds', 'الأسرّة'),
                          value: '${d.beds ?? '-'}',
                        ),
                        _SpecItem(
                          label: tr('Baths', 'الحمّامات'),
                          value: d.bathrooms?.toString() ?? '-',
                        ),
                      ],
                    ),
                  ),

                  if (d.description != null &&
                      d.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      tr('About this property', 'عن العقار'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _borderSoft),
                      ),
                      child: Text(
                        d.description!,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 13.5,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],

                  if (d.amenities.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      tr('Amenities', 'المرافق'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: d.amenities
                          .map(
                            (am) => Chip(
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: _borderSoft),
                              label: Text(
                                am.name,
                                style: const TextStyle(
                                  color: _navy,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],

                  if (d.securityDeposit != null && d.securityDeposit! > 0) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _bgWarm,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _borderSoft),
                      ),
                      child: Text(
                        tr(
                          'Security Deposit: ${d.currency} ${d.securityDeposit!.toStringAsFixed(0)}',
                          'مبلغ التأمين: ${d.securityDeposit!.toStringAsFixed(0)} ج.م',
                        ),
                        style: const TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
    );
  }
}

class _SpecItem extends StatelessWidget {
  final String label;
  final String value;

  const _SpecItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF112A46),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: Color(0xFF6E7A86),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
