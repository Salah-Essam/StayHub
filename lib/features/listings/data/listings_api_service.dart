import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:stayhub/features/auth/data/auth_service.dart';
import 'package:stayhub/features/auth/data/auth_storage.dart';
import 'package:stayhub/features/listings/models/listing_models.dart';

class ListingIncompleteException implements Exception {
  final String message;
  final List<String> missingFields;

  ListingIncompleteException({
    required this.message,
    required this.missingFields,
  });

  @override
  String toString() => '$message (${missingFields.join(', ')})';
}

class ListingsApiService {
  final Dio _dio;

  ListingsApiService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: '${AuthService.defaultBaseUrl}/api/v1',
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 15),
              headers: {'Accept': 'application/json'},
            ),
          );

  Future<Options> _authOptions({bool isMultipart = false}) async {
    final token = await AuthStorage.instance.readAccessToken();
    return Options(
      headers: {
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        if (!isMultipart) 'Content-Type': 'application/json',
      },
    );
  }

  // -------------------- Locations & Categories --------------------

  Future<List<GovernorateModel>> getGovernorates() async {
    final res = await _dio.get('/locations/governorates');
    final list = res.data as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(GovernorateModel.fromJson)
        .toList();
  }

  Future<GovernorateModel> getGovernorateWithAreas(int governorateId) async {
    final res = await _dio.get('/locations/governorates/$governorateId/areas');
    return GovernorateModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<CategoryModel>> getCategories() async {
    final res = await _dio.get('/categories');
    final list = res.data as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(CategoryModel.fromJson)
        .toList();
  }

  // -------------------- Host Listing Lifecycle --------------------

  Future<ListingDetailsModel> createListingDraft() async {
    final res = await _dio.post('/listings', options: await _authOptions());
    return ListingDetailsModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<ListingSummaryModel>> getMyListings() async {
    final res = await _dio.get(
      '/listings/my-listings',
      options: await _authOptions(),
    );
    final list = res.data as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(ListingSummaryModel.fromJson)
        .toList();
  }

  Future<ListingDetailsModel> getListingDetails(int listingId) async {
    final res = await _dio.get(
      '/listings/$listingId',
      options: await _authOptions(),
    );
    return ListingDetailsModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<ListingDetailsModel> updateListingDetails(
    int listingId, {
    String? title,
    String? description,
    int? categoryId,
    int? maxGuests,
    int? bedrooms,
    int? beds,
    double? bathrooms,
  }) async {
    final payload = <String, dynamic>{
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (categoryId != null) 'categoryId': categoryId,
      if (maxGuests != null) 'maxGuests': maxGuests,
      if (bedrooms != null) 'bedrooms': bedrooms,
      if (beds != null) 'beds': beds,
      if (bathrooms != null) 'bathrooms': bathrooms,
    };

    final res = await _dio.patch(
      '/listings/$listingId/details',
      data: payload,
      options: await _authOptions(),
    );
    return ListingDetailsModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<ListingDetailsModel> updateListingLocation(
    int listingId, {
    required int areaId,
    required double latitude,
    required double longitude,
  }) async {
    final res = await _dio.patch(
      '/listings/$listingId/location',
      data: {'areaId': areaId, 'latitude': latitude, 'longitude': longitude},
      options: await _authOptions(),
    );
    return ListingDetailsModel.fromJson(res.data as Map<String, dynamic>);
  }

  // -------------------- Amenities, Images & Pricing --------------------

  Future<List<AmenityModel>> getAmenities() async {
    final res = await _dio.get('/amenities');
    final list = res.data as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(AmenityModel.fromJson)
        .toList();
  }

  Future<List<AmenityModel>> setListingAmenities(
    int listingId,
    List<int> amenityIds,
  ) async {
    final res = await _dio.put(
      '/listings/$listingId/amenities',
      data: {'amenityIds': amenityIds},
      options: await _authOptions(),
    );
    final list = res.data as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(AmenityModel.fromJson)
        .toList();
  }

  Future<ListingPhotoModel> uploadListingImage(
    int listingId,
    File imageFile,
  ) async {
    final fileName = imageFile.path.split('/').last;
    final formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(imageFile.path, filename: fileName),
    });

    final res = await _dio.post(
      '/listings/$listingId/images',
      data: formData,
      options: await _authOptions(isMultipart: true),
    );
    return ListingPhotoModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<ListingPhotoModel>> updateListingImage(
    int listingId,
    int imageId, {
    int? sortOrder,
    bool? isCover,
  }) async {
    final res = await _dio.patch(
      '/listings/$listingId/images/$imageId',
      data: {
        if (sortOrder != null) 'sortOrder': sortOrder,
        if (isCover != null) 'isCover': isCover,
      },
      options: await _authOptions(),
    );
    final list = res.data as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(ListingPhotoModel.fromJson)
        .toList();
  }

  Future<void> deleteListingImage(int listingId, int imageId) async {
    await _dio.delete(
      '/listings/$listingId/images/$imageId',
      options: await _authOptions(),
    );
  }

  Future<double> getSmartPriceSuggestion(
    int listingId, {
    required String category,
    required String area,
    required double latitude,
    required double longitude,
    required int maxGuests,
    required int bedrooms,
    required int beds,
    required double bathrooms,
    required List<String> amenities,
  }) async {
    final res = await _dio.post(
      '/listings/$listingId/pricing/suggestion',
      data: {
        'category': category,
        'area': area,
        'latitude': latitude,
        'longitude': longitude,
        'maxGuests': maxGuests,
        'bedrooms': bedrooms,
        'beds': beds,
        'bathrooms': bathrooms,
        'amenities': amenities,
      },
      options: await _authOptions(),
    );
    final data = res.data as Map<String, dynamic>;
    return (data['suggestedNightlyPrice'] as num).toDouble();
  }

  Future<Map<String, dynamic>> updateListingPricing(
    int listingId, {
    double? nightlyPrice,
    double? securityDeposit,
  }) async {
    final res = await _dio.patch(
      '/listings/$listingId/pricing',
      data: {
        if (nightlyPrice != null) 'nightlyPrice': nightlyPrice,
        if (securityDeposit != null) 'securityDeposit': securityDeposit,
      },
      options: await _authOptions(),
    );
    return res.data as Map<String, dynamic>;
  }

  // -------------------- Submit & Reviews --------------------

  Future<Map<String, dynamic>> submitListingForReview(int listingId) async {
    try {
      final res = await _dio.post(
        '/listings/$listingId/submit',
        options: await _authOptions(),
      );
      return res.data as Map<String, dynamic>;
    } on DioException catch (e) {
      if (e.response?.statusCode == 422 && e.response?.data is Map) {
        final body = e.response!.data as Map<String, dynamic>;
        final missing = (body['missing'] as List<dynamic>? ?? [])
            .map((item) => item.toString())
            .toList();
        throw ListingIncompleteException(
          message: (body['error'] ?? 'Listing is incomplete').toString(),
          missingFields: missing,
        );
      }
      rethrow;
    }
  }

  Future<List<ListingReviewModel>> getListingReviews(int listingId) async {
    final res = await _dio.get(
      '/listings/$listingId/reviews',
      options: await _authOptions(),
    );
    final list = res.data as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(ListingReviewModel.fromJson)
        .toList();
  }

  // -------------------- Admin Listing Review --------------------

  Future<List<ListingDetailsModel>> getAdminListings({
    String status = 'PENDING_REVIEW',
  }) async {
    final res = await _dio.get(
      '/admin/listings',
      queryParameters: {'status': status},
      options: await _authOptions(),
    );
    final list = res.data as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(ListingDetailsModel.fromJson)
        .toList();
  }

  Future<ListingDetailsModel> getAdminListingDetails(int listingId) async {
    final res = await _dio.get(
      '/admin/listings/$listingId',
      options: await _authOptions(),
    );
    return ListingDetailsModel.fromJson(res.data as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> submitAdminDecision(
    int listingId, {
    required String decision, // APPROVED, REJECTED, NEEDS_CHANGES
    String? reason,
    String? adminNotes,
  }) async {
    final res = await _dio.post(
      '/admin/listings/$listingId/decision',
      data: {
        'decision': decision,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
        if (adminNotes != null && adminNotes.isNotEmpty)
          'adminNotes': adminNotes,
      },
      options: await _authOptions(),
    );
    return res.data as Map<String, dynamic>;
  }
}
