import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/features/auth/data/auth_service.dart';
import 'package:stayhub/features/listings/data/listings_api_service.dart';
import 'package:stayhub/features/listings/models/listing_models.dart';

class CreateEditListingScreen extends StatefulWidget {
  final int? listingId;
  final String? initialStatus;
  final String? existingTitle;
  final String? existingPrice;

  const CreateEditListingScreen({
    super.key,
    this.listingId,
    this.initialStatus,
    this.existingTitle,
    this.existingPrice,
  });

  @override
  State<CreateEditListingScreen> createState() =>
      _CreateEditListingScreenState();
}

class _CreateEditListingScreenState extends State<CreateEditListingScreen> {
  static const Color _bgCream = Color(0xFFF8F7F3);
  static const Color _bgWarm = Color(0xFFEFECE5);
  static const Color _navy = Color(0xFF112A46);
  static const Color _navyDeep = Color(0xFF0D2238);
  static const Color _terracotta = Color(0xFFC9694B);
  static const Color _borderSoft = Color(0xFFE9E6DE);
  static const Color _mutedSlate = Color(0xFF6E7A86);

  final ListingsApiService _api = ListingsApiService();
  final ImagePicker _picker = ImagePicker();

  int _currentStep = 0;
  int? _activeListingId;
  String _listingStatus = 'DRAFT';

  bool _isInitialLoading = true;
  bool _isSaving = false;
  bool _isSuggestingPrice = false;
  bool _isSubmitting = false;

  late TextEditingController _titleController;
  late TextEditingController _descController;
  late TextEditingController _maxGuestsController;
  late TextEditingController _bedroomsController;
  late TextEditingController _bedsController;
  late TextEditingController _bathroomsController;
  late TextEditingController _latController;
  late TextEditingController _lngController;
  late TextEditingController _priceController;
  late TextEditingController _depositController;

  List<CategoryModel> _categories = <CategoryModel>[];
  int? _selectedCategoryId;

  List<GovernorateModel> _governorates = <GovernorateModel>[];
  int? _selectedGovernorateId;
  List<AreaModel> _areas = <AreaModel>[];
  int? _selectedAreaId;

  List<AmenityModel> _allAmenities = <AmenityModel>[];
  final Set<int> _selectedAmenityIds = <int>{};

  List<ListingPhotoModel> _photos = <ListingPhotoModel>[];
  double? _suggestedPrice;
  String? _aiNegotiationMessage;
  List<ListingReviewModel> _latestReviews = <ListingReviewModel>[];

  bool get _isEditable =>
      _listingStatus == 'DRAFT' || _listingStatus == 'NEEDS_CHANGES';

  @override
  void initState() {
    super.initState();
    _activeListingId = widget.listingId;
    _listingStatus = (widget.initialStatus ?? 'DRAFT').toUpperCase();

    _titleController = TextEditingController(text: widget.existingTitle ?? '');
    _descController = TextEditingController();
    _maxGuestsController = TextEditingController(text: '2');
    _bedroomsController = TextEditingController(text: '1');
    _bedsController = TextEditingController(text: '1');
    _bathroomsController = TextEditingController(text: '1.0');
    _latController = TextEditingController(text: '31.2001');
    _lngController = TextEditingController(text: '29.9187');
    _priceController = TextEditingController(text: widget.existingPrice ?? '');
    _depositController = TextEditingController(text: '0');

    _bootstrapData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _maxGuestsController.dispose();
    _bedroomsController.dispose();
    _bedsController.dispose();
    _bathroomsController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _priceController.dispose();
    _depositController.dispose();
    super.dispose();
  }

  Future<void> _bootstrapData() async {
    setState(() => _isInitialLoading = true);

    try {
      // Load reference data independently so a disabled optional endpoint doesn't block everything
      try {
        final cats = await _api.getCategories();
        if (mounted) {
          setState(() {
            _categories = cats;
            if (cats.isNotEmpty && _selectedCategoryId == null) {
              _selectedCategoryId = cats.first.id;
            }
          });
        }
      } catch (_) {}

      try {
        final govs = await _api.getGovernorates();
        if (mounted) {
          setState(() => _governorates = govs);
        }
      } catch (_) {}

      try {
        final ams = await _api.getAmenities();
        if (mounted) {
          setState(() => _allAmenities = ams);
        }
      } catch (_) {}

      if (_activeListingId != null) {
        final details = await _api.getListingDetails(_activeListingId!);
        if (!mounted) return;
        await _applyListingDetails(details);

        if (details.status == 'NEEDS_CHANGES') {
          try {
            final reviews = await _api.getListingReviews(details.id);
            if (mounted) {
              setState(() => _latestReviews = reviews);
            }
          } catch (_) {}
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnack(
          AuthService.parseErrorMessage(
            e,
            fallback: AppLocaleController.tr(
              'Failed to load listing data.',
              'تعذر تحميل بيانات العقار.',
            ),
          ),
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isInitialLoading = false);
      }
    }
  }

  Future<void> _applyListingDetails(ListingDetailsModel d) async {
    setState(() {
      _listingStatus = d.status.toUpperCase();
      if (d.title != null && d.title!.isNotEmpty) {
        _titleController.text = d.title!;
      }
      if (d.description != null) {
        _descController.text = d.description!;
      }
      if (d.category != null) {
        _selectedCategoryId = d.category!.id;
        if (!_categories.any((c) => c.id == d.category!.id)) {
          _categories = <CategoryModel>[d.category!, ..._categories];
        }
      }
      if (d.maxGuests != null) {
        _maxGuestsController.text = d.maxGuests.toString();
      }
      if (d.bedrooms != null) {
        _bedroomsController.text = d.bedrooms.toString();
      }
      if (d.beds != null) {
        _bedsController.text = d.beds.toString();
      }
      if (d.bathrooms != null) {
        _bathroomsController.text = d.bathrooms.toString();
      }
      if (d.governorate != null) {
        _selectedGovernorateId = d.governorate!.id;
      }
      if (d.area != null) {
        _selectedAreaId = d.area!.id;
      }
      if (d.latitude != null) {
        _latController.text = d.latitude.toString();
      }
      if (d.longitude != null) {
        _lngController.text = d.longitude.toString();
      }
      _selectedAmenityIds
        ..clear()
        ..addAll(d.amenities.map((a) => a.id));
      _photos = List<ListingPhotoModel>.from(d.photos);
      if (d.nightlyPrice != null) {
        _priceController.text = d.nightlyPrice!.toStringAsFixed(0);
      }
      if (d.securityDeposit != null) {
        _depositController.text = d.securityDeposit!.toStringAsFixed(0);
      }
    });

    if (_selectedGovernorateId != null) {
      await _loadAreasForGovernorate(
        _selectedGovernorateId!,
        preserveAreaId: _selectedAreaId,
      );
    }
  }

  Future<void> _loadAreasForGovernorate(
    int governorateId, {
    int? preserveAreaId,
  }) async {
    try {
      final govWithAreas = await _api.getGovernorateWithAreas(governorateId);
      if (!mounted) return;
      setState(() {
        _areas = govWithAreas.areas;
        if (preserveAreaId != null &&
            _areas.any((a) => a.id == preserveAreaId)) {
          _selectedAreaId = preserveAreaId;
        } else {
          _selectedAreaId = _areas.isNotEmpty ? _areas.first.id : null;
        }
      });
    } catch (_) {}
  }

  Future<int?> _ensureDraftId() async {
    if (_activeListingId != null) return _activeListingId;
    try {
      final draft = await _api.createListingDraft();
      if (!mounted) return null;
      setState(() {
        _activeListingId = draft.id;
        _listingStatus = draft.status.toUpperCase();
      });
      return draft.id;
    } catch (e) {
      _handleApiError(e, fallback: 'تعذر إنشاء مسودة العقار.');
      return null;
    }
  }

  Future<bool> _saveStepOneDetailsAndLocation() async {
    final tr = AppLocaleController.tr;
    if (!_isEditable) {
      _showSnack(
        tr(
          'Editing is only allowed when status is DRAFT or NEEDS_CHANGES.',
          'التعديل متاح فقط عندما تكون الحالة DRAFT أو NEEDS_CHANGES.',
        ),
        isError: true,
      );
      return false;
    }

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _showSnack(
        tr('Please enter a listing title.', 'يرجى إدخال عنوان الإعلان.'),
        isError: true,
      );
      return false;
    }

    final maxGuests = int.tryParse(_maxGuestsController.text.trim()) ?? 1;
    final bedrooms = int.tryParse(_bedroomsController.text.trim()) ?? 0;
    final beds = int.tryParse(_bedsController.text.trim()) ?? 1;
    final bathrooms = double.tryParse(_bathroomsController.text.trim()) ?? 1.0;

    final id = await _ensureDraftId();
    if (id == null) return false;

    setState(() => _isSaving = true);
    try {
      final updated = await _api.updateListingDetails(
        id,
        title: title,
        description: _descController.text.trim(),
        categoryId: _selectedCategoryId,
        maxGuests: maxGuests < 1 ? 1 : maxGuests,
        bedrooms: bedrooms < 0 ? 0 : bedrooms,
        beds: beds < 1 ? 1 : beds,
        bathrooms: bathrooms,
      );
      if (mounted) {
        setState(() => _listingStatus = updated.status.toUpperCase());
      }

      if (_selectedAreaId != null) {
        final lat = double.tryParse(_latController.text.trim()) ?? 31.2001;
        final lng = double.tryParse(_lngController.text.trim()) ?? 29.9187;
        final locUpdated = await _api.updateListingLocation(
          id,
          areaId: _selectedAreaId!,
          latitude: lat,
          longitude: lng,
        );
        if (mounted) {
          setState(() => _listingStatus = locUpdated.status.toUpperCase());
        }
      }

      if (_selectedAmenityIds.isNotEmpty) {
        await _api.setListingAmenities(id, _selectedAmenityIds.toList());
      }

      if (mounted) {
        _showSnack(tr('Details & location saved.', 'تم حفظ التفاصيل والموقع.'));
      }
      return true;
    } catch (e) {
      _handleApiError(e, fallback: 'تعذر حفظ تفاصيل العقار.');
      return false;
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickAndUploadImage() async {
    final tr = AppLocaleController.tr;
    if (!_isEditable) {
      _showSnack(
        tr(
          'Listing cannot be edited in its current status.',
          'لا يمكن تعديل الصور في الحالة الحالية.',
        ),
        isError: true,
      );
      return;
    }

    final id = await _ensureDraftId();
    if (id == null) return;

    final XFile? picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() => _isSaving = true);
    try {
      final uploaded = await _api.uploadListingImage(id, File(picked.path));
      if (!mounted) return;
      setState(() => _photos.add(uploaded));
      _showSnack(tr('Photo uploaded.', 'تم رفع الصورة بنجاح.'));
    } catch (e) {
      _handleApiError(e, fallback: 'تعذر رفع الصورة.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _setCoverPhoto(ListingPhotoModel photo) async {
    if (_activeListingId == null || !_isEditable) return;
    setState(() => _isSaving = true);
    try {
      final reordered = await _api.updateListingImage(
        _activeListingId!,
        photo.id,
        isCover: true,
      );
      if (!mounted) return;
      setState(() => _photos = reordered);
      _showSnack(
        AppLocaleController.tr('Updated cover photo.', 'تم تعيين صورة الغلاف.'),
      );
    } catch (e) {
      _handleApiError(e, fallback: 'تعذر تحديث صورة الغلاف.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deletePhoto(ListingPhotoModel photo) async {
    if (_activeListingId == null || !_isEditable) return;
    setState(() => _isSaving = true);
    try {
      await _api.deleteListingImage(_activeListingId!, photo.id);
      if (!mounted) return;
      setState(() => _photos.removeWhere((p) => p.id == photo.id));
      _showSnack(AppLocaleController.tr('Photo removed.', 'تم حذف الصورة.'));
    } catch (e) {
      _handleApiError(e, fallback: 'تعذر حذف الصورة.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _requestSmartPriceSuggestion() async {
    final tr = AppLocaleController.tr;
    final id = await _ensureDraftId();
    if (id == null) return;

    final categoryName =
        _categories
            .where((c) => c.id == _selectedCategoryId)
            .map((c) => c.name)
            .firstOrNull ??
        'Apartment';
    final areaName =
        _areas
            .where((a) => a.id == _selectedAreaId)
            .map((a) => a.name)
            .firstOrNull ??
        'Alexandria';
    final amenityNames = _allAmenities
        .where((a) => _selectedAmenityIds.contains(a.id))
        .map((a) => a.name)
        .toList();

    setState(() => _isSuggestingPrice = true);
    try {
      final suggested = await _api.getSmartPriceSuggestion(
        id,
        category: categoryName,
        area: areaName,
        latitude: double.tryParse(_latController.text.trim()) ?? 31.2001,
        longitude: double.tryParse(_lngController.text.trim()) ?? 29.9187,
        maxGuests: int.tryParse(_maxGuestsController.text.trim()) ?? 2,
        bedrooms: int.tryParse(_bedroomsController.text.trim()) ?? 1,
        beds: int.tryParse(_bedsController.text.trim()) ?? 1,
        bathrooms: double.tryParse(_bathroomsController.text.trim()) ?? 1.0,
        amenities: amenityNames,
      );

      if (!mounted) return;
      final currentPrice =
          double.tryParse(_priceController.text.trim().replaceAll(',', '')) ??
          0;
      setState(() {
        _suggestedPrice = suggested;
        if (currentPrice > suggested * 1.35 && suggested > 0) {
          _aiNegotiationMessage = tr(
            'Your price is noticeably higher than the smart suggestion (${suggested.toStringAsFixed(0)} EGP/night), which may lower bookings.',
            'السعر أعلى بشكل ملحوظ من الاقتراح الذكي (${suggested.toStringAsFixed(0)} ج.م/ليلة)، مما قد يقلل الحجوزات.',
          );
        } else {
          _aiNegotiationMessage = null;
        }
      });
    } catch (e) {
      _handleApiError(e, fallback: 'تعذر جلب اقتراح السعر الذكي.');
    } finally {
      if (mounted) setState(() => _isSuggestingPrice = false);
    }
  }

  Future<void> _savePricingAndSubmitForReview() async {
    final tr = AppLocaleController.tr;
    if (!_isEditable) {
      _showSnack(
        tr(
          'Listing cannot be submitted in its current status.',
          'لا يمكن إرسال العقار للمراجعة في حالته الحالية.',
        ),
        isError: true,
      );
      return;
    }

    final id = await _ensureDraftId();
    if (id == null) return;

    final nightly = double.tryParse(
      _priceController.text.trim().replaceAll(',', ''),
    );
    if (nightly == null || nightly <= 0) {
      _showSnack(
        tr(
          'Please enter a valid nightly price greater than 0.',
          'يرجى إدخال سعر ليلة صحيح أكبر من صفر.',
        ),
        isError: true,
      );
      return;
    }

    final deposit =
        double.tryParse(_depositController.text.trim().replaceAll(',', '')) ??
        0;

    setState(() => _isSubmitting = true);
    try {
      await _api.updateListingPricing(
        id,
        nightlyPrice: nightly,
        securityDeposit: deposit >= 0 ? deposit : 0,
      );

      await _api.submitListingForReview(id);

      if (!mounted) return;
      _showSnack(
        tr(
          'Listing submitted for admin review!',
          'تم حفظ التسعير وإرسال العقار للمراجعة بنجاح!',
        ),
      );
      Navigator.pop(context, true);
    } on ListingIncompleteException catch (e) {
      if (!mounted) return;
      final missingStr = e.missingFields.isEmpty
          ? e.message
          : '${tr('Missing fields:', 'حقول ناقصة:')} ${e.missingFields.join(', ')}';
      _showSnack(missingStr, isError: true);
    } catch (e) {
      _handleApiError(e, fallback: 'تعذر إرسال العقار للمراجعة.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _handleApiError(Object error, {required String fallback}) {
    if (!mounted) return;
    final tr = AppLocaleController.tr;
    String message = AuthService.parseErrorMessage(error, fallback: fallback);

    if (error is DioException) {
      final code = error.response?.statusCode;
      if (code == 409) {
        message = tr(
          'This listing can only be edited when status is DRAFT or NEEDS_CHANGES.',
          'لا يمكن التعديل إلا عندما تكون حالة العقار DRAFT أو NEEDS_CHANGES.',
        );
      } else if (code == 403) {
        message = tr(
          'You do not have permission for this listing.',
          'ليس لديك صلاحية لتعديل هذا العقار.',
        );
      }
    }

    _showSnack(message, isError: true);
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? const Color(0xFFB93838) : _navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;

    return Scaffold(
      backgroundColor: _bgCream,
      appBar: AppBar(
        backgroundColor: _navyDeep,
        foregroundColor: Colors.white,
        title: Text(
          _activeListingId == null
              ? tr('Create New Listing', 'إضافة عقار جديد')
              : tr(
                  'Listing #$_activeListingId ($_listingStatus)',
                  'عقار #$_activeListingId ($_listingStatus)',
                ),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        actions: const [LanguageToggleButton()],
      ),
      body: _isInitialLoading
          ? const Center(child: CircularProgressIndicator(color: _terracotta))
          : Column(
              children: [
                if (_listingStatus == 'NEEDS_CHANGES' &&
                    _latestReviews.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEFE6),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _terracotta.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(
                            'Requested Changes (${_latestReviews.first.reason ?? 'Review'})',
                            'التعديلات المطلوبة (${_latestReviews.first.reason ?? 'مراجعة'})',
                          ),
                          style: const TextStyle(
                            color: _terracotta,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        if (_latestReviews.first.adminNotes != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _latestReviews.first.adminNotes!,
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                Expanded(
                  child: Stepper(
                    currentStep: _currentStep,
                    onStepTapped: (idx) => setState(() => _currentStep = idx),
                    onStepContinue: () async {
                      if (_isSaving || _isSubmitting) return;
                      if (_currentStep == 0) {
                        final ok = await _saveStepOneDetailsAndLocation();
                        if (ok && mounted) {
                          setState(() => _currentStep = 1);
                        }
                      } else if (_currentStep == 1) {
                        setState(() => _currentStep = 2);
                      } else {
                        await _savePricingAndSubmitForReview();
                      }
                    },
                    onStepCancel: () {
                      if (_currentStep > 0) {
                        setState(() => _currentStep--);
                      }
                    },
                    controlsBuilder: (context, details) {
                      final isLast = _currentStep == 2;
                      final busy = _isSaving || _isSubmitting;
                      return Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Row(
                          children: [
                            ElevatedButton(
                              onPressed: busy ? null : details.onStepContinue,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isLast ? _terracotta : _navy,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: busy
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      isLast
                                          ? tr(
                                              'Save & Submit for Review',
                                              'حفظ وإرسال للمراجعة',
                                            )
                                          : tr(
                                              'Save & Continue',
                                              'حفظ ومتابعة',
                                            ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                            ),
                            if (_currentStep > 0) ...[
                              const SizedBox(width: 10),
                              TextButton(
                                onPressed: busy ? null : details.onStepCancel,
                                child: Text(
                                  tr('Back', 'رجوع'),
                                  style: const TextStyle(color: _mutedSlate),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                    steps: [
                      // Step 1: Details, Location & Amenities
                      Step(
                        title: Text(
                          tr(
                            'Details, Location & Amenities',
                            'التفاصيل والموقع والمرافق',
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        isActive: _currentStep >= 0,
                        content: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _titleController,
                              maxLength: 150,
                              decoration: InputDecoration(
                                labelText: tr('Listing Title', 'عنوان الإعلان'),
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _descController,
                              maxLines: 3,
                              decoration: InputDecoration(
                                labelText: tr('Description', 'وصف العقار'),
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (_categories.isNotEmpty)
                              DropdownButtonFormField<int>(
                                key: ValueKey<int?>(_selectedCategoryId),
                                initialValue: _selectedCategoryId,
                                decoration: InputDecoration(
                                  labelText: tr('Category', 'التصنيف'),
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                items: _categories
                                    .map(
                                      (c) => DropdownMenuItem<int>(
                                        value: c.id,
                                        child: Text(c.name),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) =>
                                    setState(() => _selectedCategoryId = val),
                              ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _maxGuestsController,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: tr('Max Guests', 'الضيوف'),
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _bedroomsController,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: tr('Bedrooms', 'الغرف'),
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _bedsController,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: tr('Beds', 'الأسرّة'),
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _bathroomsController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: InputDecoration(
                                      labelText: tr('Bathrooms', 'الحمّامات'),
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (_governorates.isNotEmpty)
                              DropdownButtonFormField<int>(
                                key: ValueKey<int?>(_selectedGovernorateId),
                                initialValue: _selectedGovernorateId,
                                decoration: InputDecoration(
                                  labelText: tr('Governorate', 'المحافظة'),
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                items: _governorates
                                    .map(
                                      (g) => DropdownMenuItem<int>(
                                        value: g.id,
                                        child: Text(g.name),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  setState(() => _selectedGovernorateId = val);
                                  if (val != null) {
                                    _loadAreasForGovernorate(val);
                                  }
                                },
                              ),
                            if (_areas.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              DropdownButtonFormField<int>(
                                key: ValueKey<int?>(_selectedAreaId),
                                initialValue: _selectedAreaId,
                                decoration: InputDecoration(
                                  labelText: tr('Area', 'المنطقة / الحي'),
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                items: _areas
                                    .map(
                                      (a) => DropdownMenuItem<int>(
                                        value: a.id,
                                        child: Text(a.name),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) =>
                                    setState(() => _selectedAreaId = val),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _latController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                          signed: true,
                                        ),
                                    decoration: InputDecoration(
                                      labelText: tr('Latitude', 'خط العرض'),
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _lngController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                          signed: true,
                                        ),
                                    decoration: InputDecoration(
                                      labelText: tr('Longitude', 'خط الطول'),
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_allAmenities.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                tr('Amenities', 'المرافق'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: _navy,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: _allAmenities.map((am) {
                                  final selected = _selectedAmenityIds.contains(
                                    am.id,
                                  );
                                  return FilterChip(
                                    label: Text(am.name),
                                    selected: selected,
                                    selectedColor: _terracotta.withValues(
                                      alpha: 0.18,
                                    ),
                                    checkmarkColor: _terracotta,
                                    onSelected: (val) {
                                      setState(() {
                                        if (val) {
                                          _selectedAmenityIds.add(am.id);
                                        } else {
                                          _selectedAmenityIds.remove(am.id);
                                        }
                                      });
                                    },
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),

                      // Step 2: Listing Images
                      Step(
                        title: Text(
                          tr('Photos', 'صور العقار'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        isActive: _currentStep >= 1,
                        content: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _isSaving
                                    ? null
                                    : _pickAndUploadImage,
                                icon: const Icon(
                                  Icons.add_photo_alternate_rounded,
                                  color: _terracotta,
                                ),
                                label: Text(
                                  tr('Upload Listing Image', 'رفع صورة للعقار'),
                                  style: const TextStyle(
                                    color: _navy,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (_photos.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: _borderSoft),
                                ),
                                child: Text(
                                  tr(
                                    'No photos uploaded yet.',
                                    'لم يتم رفع صور لهذا العقار بعد.',
                                  ),
                                  style: const TextStyle(color: _mutedSlate),
                                ),
                              )
                            else
                              ..._photos.map((photo) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: photo.isCover
                                          ? _terracotta
                                          : _borderSoft,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.network(
                                          photo.url,
                                          width: 68,
                                          height: 54,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                                width: 68,
                                                height: 54,
                                                color: _bgWarm,
                                                child: const Icon(
                                                  Icons.image_rounded,
                                                  color: _navy,
                                                ),
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              photo.isCover
                                                  ? tr(
                                                      'Cover Photo (#${photo.sortOrder})',
                                                      'صورة الغلاف (#${photo.sortOrder})',
                                                    )
                                                  : tr(
                                                      'Photo #${photo.sortOrder}',
                                                      'صورة #${photo.sortOrder}',
                                                    ),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13,
                                                color: _navy,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (!photo.isCover)
                                        IconButton(
                                          tooltip: tr(
                                            'Set as Cover',
                                            'تعيين كغلاف',
                                          ),
                                          onPressed: () =>
                                              _setCoverPhoto(photo),
                                          icon: const Icon(
                                            Icons.star_border_rounded,
                                            color: _terracotta,
                                          ),
                                        ),
                                      IconButton(
                                        tooltip: tr('Delete', 'حذف'),
                                        onPressed: () => _deletePhoto(photo),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: Color(0xFFB93838),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),

                      // Step 3: Smart Pricing & Submit
                      Step(
                        title: Text(
                          tr('Pricing & Submit', 'التسعير والإرسال'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        isActive: _currentStep >= 2,
                        content: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _isSuggestingPrice
                                    ? null
                                    : _requestSmartPriceSuggestion,
                                icon: _isSuggestingPrice
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.auto_awesome_rounded,
                                        color: _terracotta,
                                      ),
                                label: Text(
                                  tr(
                                    'Generate Smart Price Suggestion',
                                    'طلب اقتراح تسعير ذكي',
                                  ),
                                  style: const TextStyle(
                                    color: _navy,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            if (_suggestedPrice != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _bgWarm,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: _borderSoft),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        tr(
                                          'Suggested: ${_suggestedPrice!.toStringAsFixed(0)} EGP / night',
                                          'السعر المقترح: ${_suggestedPrice!.toStringAsFixed(0)} ج.م / ليلة',
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: _navy,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        setState(() {
                                          _priceController.text =
                                              _suggestedPrice!.toStringAsFixed(
                                                0,
                                              );
                                          _aiNegotiationMessage = null;
                                        });
                                      },
                                      child: Text(
                                        tr('Apply', 'تطبيق'),
                                        style: const TextStyle(
                                          color: _terracotta,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (_aiNegotiationMessage != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF4D6),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _aiNegotiationMessage!,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF946000),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            TextField(
                              controller: _priceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: tr(
                                  'Nightly Price (EGP)',
                                  'السعر لليلة (ج.م)',
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _depositController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: tr(
                                  'Security Deposit (EGP)',
                                  'مبلغ التأمين (ج.م)',
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
