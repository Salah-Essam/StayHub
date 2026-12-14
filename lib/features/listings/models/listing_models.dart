class GovernorateModel {
  final int id;
  final String name;
  final List<AreaModel> areas;

  const GovernorateModel({
    required this.id,
    required this.name,
    this.areas = const [],
  });

  factory GovernorateModel.fromJson(Map<String, dynamic> json) {
    final rawAreas = json['areas'];
    return GovernorateModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      areas: rawAreas is List
          ? rawAreas
                .whereType<Map<String, dynamic>>()
                .map(AreaModel.fromJson)
                .toList()
          : const [],
    );
  }
}

class AreaModel {
  final int id;
  final String name;

  const AreaModel({required this.id, required this.name});

  factory AreaModel.fromJson(Map<String, dynamic> json) {
    return AreaModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
    );
  }
}

class CategoryModel {
  final int id;
  final String name;
  final String? imageUrl;

  const CategoryModel({required this.id, required this.name, this.imageUrl});

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      imageUrl: json['imageUrl']?.toString(),
    );
  }
}

class AmenityModel {
  final int id;
  final String name;
  final String? icon;

  const AmenityModel({required this.id, required this.name, this.icon});

  factory AmenityModel.fromJson(Map<String, dynamic> json) {
    return AmenityModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      icon: json['icon']?.toString(),
    );
  }
}

class ListingPhotoModel {
  final int id;
  final String url;
  final int sortOrder;
  final bool isCover;

  const ListingPhotoModel({
    required this.id,
    required this.url,
    required this.sortOrder,
    required this.isCover,
  });

  factory ListingPhotoModel.fromJson(Map<String, dynamic> json) {
    final int order = (json['sortOrder'] as num?)?.toInt() ?? 1;
    return ListingPhotoModel(
      id: (json['id'] as num).toInt(),
      url: (json['url'] ?? '').toString(),
      sortOrder: order,
      isCover: json['isCover'] is bool ? json['isCover'] as bool : order == 1,
    );
  }
}

class ListingSummaryModel {
  final int id;
  final String? title;
  final String status;
  final String? coverImageUrl;
  final double? nightlyPrice;
  final String? updatedAt;

  const ListingSummaryModel({
    required this.id,
    this.title,
    required this.status,
    this.coverImageUrl,
    this.nightlyPrice,
    this.updatedAt,
  });

  bool get isEditable => status == 'DRAFT' || status == 'NEEDS_CHANGES';

  factory ListingSummaryModel.fromJson(Map<String, dynamic> json) {
    return ListingSummaryModel(
      id: (json['id'] as num).toInt(),
      title: json['title']?.toString(),
      status: (json['status'] ?? 'DRAFT').toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      nightlyPrice: (json['nightlyPrice'] as num?)?.toDouble(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class ListingReviewModel {
  final int id;
  final String decision;
  final String? reason;
  final String? adminNotes;
  final String? reviewedAt;

  const ListingReviewModel({
    required this.id,
    required this.decision,
    this.reason,
    this.adminNotes,
    this.reviewedAt,
  });

  factory ListingReviewModel.fromJson(Map<String, dynamic> json) {
    return ListingReviewModel(
      id: (json['id'] as num).toInt(),
      decision: (json['decision'] ?? '').toString(),
      reason: json['reason']?.toString(),
      adminNotes: json['adminNotes']?.toString(),
      reviewedAt: json['reviewedAt']?.toString(),
    );
  }
}

class ListingDetailsModel {
  final int id;
  final int? hostId;
  final String status;
  final String? title;
  final String? description;
  final CategoryModel? category;
  final int? maxGuests;
  final int? bedrooms;
  final int? beds;
  final double? bathrooms;
  final GovernorateModel? governorate;
  final AreaModel? area;
  final double? latitude;
  final double? longitude;
  final List<AmenityModel> amenities;
  final List<ListingPhotoModel> photos;
  final double? nightlyPrice;
  final double? securityDeposit;
  final String currency;
  final Map<String, dynamic>? policies;
  final String? createdAt;
  final String? updatedAt;
  final String? submittedAt;
  final String? publishedAt;

  const ListingDetailsModel({
    required this.id,
    this.hostId,
    required this.status,
    this.title,
    this.description,
    this.category,
    this.maxGuests,
    this.bedrooms,
    this.beds,
    this.bathrooms,
    this.governorate,
    this.area,
    this.latitude,
    this.longitude,
    this.amenities = const [],
    this.photos = const [],
    this.nightlyPrice,
    this.securityDeposit,
    this.currency = 'EGP',
    this.policies,
    this.createdAt,
    this.updatedAt,
    this.submittedAt,
    this.publishedAt,
  });

  bool get isEditable => status == 'DRAFT' || status == 'NEEDS_CHANGES';

  factory ListingDetailsModel.fromJson(Map<String, dynamic> json) {
    final location = json['location'] as Map<String, dynamic>?;
    final capacity = json['capacity'] as Map<String, dynamic>?;
    final pricing = json['pricing'] as Map<String, dynamic>?;
    final rawAmenities = json['amenities'];
    final rawPhotos = json['photos'] ?? json['images'];

    // Supports both GET /listings/{id} and GET /admin/listings/{id} shapes
    GovernorateModel? gov;
    if (location?['governorate'] is Map<String, dynamic>) {
      gov = GovernorateModel.fromJson(
        location!['governorate'] as Map<String, dynamic>,
      );
    } else if (location?['governorateId'] != null) {
      gov = GovernorateModel(
        id: (location!['governorateId'] as num).toInt(),
        name: (location['governorateName'] ?? '').toString(),
      );
    }

    AreaModel? areaModel;
    if (location?['area'] is Map<String, dynamic>) {
      areaModel = AreaModel.fromJson(location!['area'] as Map<String, dynamic>);
    } else if (location?['areaId'] != null) {
      areaModel = AreaModel(
        id: (location!['areaId'] as num).toInt(),
        name: (location['areaName'] ?? '').toString(),
      );
    }

    return ListingDetailsModel(
      id: (json['id'] as num).toInt(),
      hostId: (json['hostId'] as num?)?.toInt(),
      status: (json['status'] ?? 'DRAFT').toString(),
      title: json['title']?.toString(),
      description: json['description']?.toString(),
      category: json['category'] is Map<String, dynamic>
          ? CategoryModel.fromJson(json['category'] as Map<String, dynamic>)
          : null,
      maxGuests: ((json['maxGuests'] ?? capacity?['maxGuests']) as num?)
          ?.toInt(),
      bedrooms: ((json['bedrooms'] ?? capacity?['bedrooms']) as num?)?.toInt(),
      beds: ((json['beds'] ?? capacity?['beds']) as num?)?.toInt(),
      bathrooms: ((json['bathrooms'] ?? capacity?['bathrooms']) as num?)
          ?.toDouble(),
      governorate: gov,
      area: areaModel,
      latitude: (location?['latitude'] as num?)?.toDouble(),
      longitude: (location?['longitude'] as num?)?.toDouble(),
      amenities: rawAmenities is List
          ? rawAmenities
                .whereType<Map<String, dynamic>>()
                .map(AmenityModel.fromJson)
                .toList()
          : const [],
      photos: rawPhotos is List
          ? rawPhotos
                .whereType<Map<String, dynamic>>()
                .map(ListingPhotoModel.fromJson)
                .toList()
          : const [],
      nightlyPrice:
          ((pricing?['nightlyPrice'] ?? json['pricePerNight']) as num?)
              ?.toDouble(),
      securityDeposit:
          ((pricing?['securityDeposit'] ?? pricing?['security Deposit'])
                  as num?)
              ?.toDouble(),
      currency: (pricing?['currency'] ?? json['currency'] ?? 'EGP').toString(),
      policies: json['policies'] is Map<String, dynamic>
          ? json['policies'] as Map<String, dynamic>
          : null,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
      submittedAt: json['submittedAt']?.toString(),
      publishedAt: json['publishedAt']?.toString(),
    );
  }
}
