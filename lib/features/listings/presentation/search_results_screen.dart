import 'dart:async';

import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/features/auth/data/auth_service.dart';
import 'package:stayhub/features/listings/data/listings_api_service.dart';
import 'package:stayhub/features/listings/models/listing_models.dart';
import 'package:stayhub/features/listings/presentation/property_details_screen.dart';

class SearchResultsScreen extends StatefulWidget {
  final String? initialQuery;
  final int? initialGovernorateId;
  final int? initialAreaId;
  final int? initialCategoryId;
  final List<ListingDetailsModel>? initialListings;

  const SearchResultsScreen({
    super.key,
    this.initialQuery,
    this.initialGovernorateId,
    this.initialAreaId,
    this.initialCategoryId,
    this.initialListings,
  });

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  static const Color _bgCream = Color(0xFFF8F7F3);
  static const Color _bgWarm = Color(0xFFEFECE5);
  static const Color _navy = Color(0xFF112A46);
  static const Color _navyDeep = Color(0xFF0D2238);
  static const Color _terracotta = Color(0xFFC9694B);
  static const Color _borderSoft = Color(0xFFE9E6DE);
  static const Color _mutedSlate = Color(0xFF6E7A86);

  final ListingsApiService _api = ListingsApiService();
  late final TextEditingController _searchController;

  List<GovernorateModel> _governorates = <GovernorateModel>[];
  List<AreaModel> _areas = <AreaModel>[];
  List<CategoryModel> _categories = <CategoryModel>[];
  List<ListingDetailsModel> _allListings = <ListingDetailsModel>[];

  int? _selectedGovernorateId;
  int? _selectedAreaId;
  int? _selectedCategoryId;
  double _maxNightlyPrice = 20000;
  String _sortBy = 'default';
  bool _isLoadingLookups = true;
  String? _lookupError;
  final Set<int> _savedIds = <int>{};

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery ?? '');
    _selectedGovernorateId = widget.initialGovernorateId;
    _selectedAreaId = widget.initialAreaId;
    _selectedCategoryId = widget.initialCategoryId;
    _allListings = List<ListingDetailsModel>.from(
      widget.initialListings ?? <ListingDetailsModel>[],
    );
    _loadFiltersData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFiltersData() async {
    setState(() {
      _isLoadingLookups = true;
      _lookupError = null;
    });

    try {
      final govs = await _api.getGovernorates();
      if (mounted) {
        setState(() => _governorates = govs);
      }

      if (_selectedGovernorateId != null) {
        await _loadAreasForGovernorate(
          _selectedGovernorateId!,
          preserveAreaId: _selectedAreaId,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _lookupError = AuthService.parseErrorMessage(
            e,
            fallback: AppLocaleController.tr(
              'Could not load governorates.',
              'تعذر تحميل قائمة المحافظات.',
            ),
          );
        });
      }
    }

    // Categories endpoint may be disabled on backend; handle gracefully
    try {
      final cats = await _api.getCategories();
      if (mounted) {
        setState(() => _categories = cats);
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _isLoadingLookups = false);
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
          _selectedAreaId = null;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _areas = <AreaModel>[];
          _selectedAreaId = null;
        });
      }
    }
  }

  void _resetAllFilters() {
    setState(() {
      _searchController.clear();
      _selectedGovernorateId = null;
      _selectedAreaId = null;
      _areas = <AreaModel>[];
      _selectedCategoryId = null;
      _maxNightlyPrice = 20000;
      _sortBy = 'default';
    });
  }

  List<ListingDetailsModel> _filteredListings() {
    final query = _searchController.text.trim().toLowerCase();

    final list = _allListings.where((item) {
      if (item.status.isNotEmpty &&
          item.status != 'PUBLISHED' &&
          widget.initialListings == null) {
        return false;
      }

      if (_selectedGovernorateId != null &&
          item.governorate?.id != _selectedGovernorateId) {
        return false;
      }

      if (_selectedAreaId != null && item.area?.id != _selectedAreaId) {
        return false;
      }

      if (_selectedCategoryId != null &&
          item.category?.id != _selectedCategoryId) {
        return false;
      }

      if (item.nightlyPrice != null && item.nightlyPrice! > _maxNightlyPrice) {
        return false;
      }

      if (query.isNotEmpty) {
        final titleMatch = (item.title ?? '').toLowerCase().contains(query);
        final descMatch = (item.description ?? '').toLowerCase().contains(
          query,
        );
        final govMatch = (item.governorate?.name ?? '').toLowerCase().contains(
          query,
        );
        final areaMatch = (item.area?.name ?? '').toLowerCase().contains(query);
        final catMatch = (item.category?.name ?? '').toLowerCase().contains(
          query,
        );
        if (!titleMatch && !descMatch && !govMatch && !areaMatch && !catMatch) {
          return false;
        }
      }

      return true;
    }).toList();

    if (_sortBy == 'price_low') {
      list.sort(
        (a, b) => (a.nightlyPrice ?? double.infinity).compareTo(
          b.nightlyPrice ?? double.infinity,
        ),
      );
    } else if (_sortBy == 'price_high') {
      list.sort((a, b) => (b.nightlyPrice ?? 0).compareTo(a.nightlyPrice ?? 0));
    }

    return list;
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: _navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;
    final results = _filteredListings();

    final selectedGovName = _governorates
        .where((g) => g.id == _selectedGovernorateId)
        .map((g) => g.name)
        .firstOrNull;
    final selectedAreaName = _areas
        .where((a) => a.id == _selectedAreaId)
        .map((a) => a.name)
        .firstOrNull;

    return Scaffold(
      backgroundColor: _bgCream,
      appBar: AppBar(
        backgroundColor: _navyDeep,
        foregroundColor: Colors.white,
        title: Text(
          tr('Search & Filter Listings', 'البحث والفلترة'),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: tr('Refresh', 'تحديث'),
            onPressed: _isLoadingLookups ? null : _loadFiltersData,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const LanguageToggleButton(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Search box + sort
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _borderSoft),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: tr(
                      'Search by title, area, or governorate...',
                      'ابحث بالعنوان أو المنطقة أو المحافظة...',
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _terracotta,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                    filled: true,
                    fillColor: _bgCream,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE0DCD3)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE0DCD3)),
                    ),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),

                if (_isLoadingLookups)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: LinearProgressIndicator(color: _terracotta),
                  )
                else ...[
                  if (_lookupError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _lookupError!,
                        style: const TextStyle(
                          color: _terracotta,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                  // Governorate dropdown
                  DropdownButtonFormField<int?>(
                    key: ValueKey<int?>(_selectedGovernorateId),
                    initialValue: _selectedGovernorateId,
                    decoration: InputDecoration(
                      labelText: tr('Governorate', 'المحافظة'),
                      filled: true,
                      fillColor: _bgCream,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      isDense: true,
                    ),
                    items: <DropdownMenuItem<int?>>[
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text(tr('All Governorates', 'كل المحافظات')),
                      ),
                      ..._governorates.map(
                        (g) => DropdownMenuItem<int?>(
                          value: g.id,
                          child: Text(g.name),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      setState(() {
                        _selectedGovernorateId = val;
                        _selectedAreaId = null;
                        _areas = <AreaModel>[];
                      });
                      if (val != null) {
                        _loadAreasForGovernorate(val);
                      }
                    },
                  ),

                  // Area dropdown (loaded from GET /locations/governorates/{id}/areas)
                  if (_areas.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int?>(
                      key: ValueKey<int?>(_selectedAreaId),
                      initialValue: _selectedAreaId,
                      decoration: InputDecoration(
                        labelText: tr('Area', 'المنطقة / الحي'),
                        filled: true,
                        fillColor: _bgCream,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        isDense: true,
                      ),
                      items: <DropdownMenuItem<int?>>[
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(tr('All Areas', 'كل المناطق')),
                        ),
                        ..._areas.map(
                          (a) => DropdownMenuItem<int?>(
                            value: a.id,
                            child: Text(a.name),
                          ),
                        ),
                      ],
                      onChanged: (val) => setState(() => _selectedAreaId = val),
                    ),
                  ],

                  // Categories chips (if GET /categories returns items)
                  if (_categories.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      tr('Category', 'التصنيف'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text(tr('All', 'الكل')),
                            selected: _selectedCategoryId == null,
                            selectedColor: _navy,
                            labelStyle: TextStyle(
                              color: _selectedCategoryId == null
                                  ? Colors.white
                                  : _navy,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedCategoryId = null),
                          ),
                          const SizedBox(width: 8),
                          ..._categories.map((cat) {
                            final selected = _selectedCategoryId == cat.id;
                            return Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                label: Text(cat.name),
                                selected: selected,
                                selectedColor: _navy,
                                labelStyle: TextStyle(
                                  color: selected ? Colors.white : _navy,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                                onSelected: (_) => setState(
                                  () => _selectedCategoryId = selected
                                      ? null
                                      : cat.id,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ],

                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      tr('Max nightly:', 'الحد الأقصى لليلة:'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _mutedSlate,
                      ),
                    ),
                    Expanded(
                      child: Slider(
                        value: _maxNightlyPrice,
                        min: 500,
                        max: 50000,
                        divisions: 99,
                        activeColor: _terracotta,
                        inactiveColor: _bgWarm,
                        onChanged: (v) => setState(() => _maxNightlyPrice = v),
                      ),
                    ),
                    Text(
                      tr(
                        '${_maxNightlyPrice.round()} EGP',
                        '${_maxNightlyPrice.round()} ج.م',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _terracotta,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    DropdownButton<String>(
                      value: _sortBy,
                      underline: const SizedBox.shrink(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _navy,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'default',
                          child: Text(
                            tr('Sort: Default', 'الترتيب: الافتراضي'),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'price_low',
                          child: Text(
                            tr('Price: Low to High', 'السعر: من الأقل للأعلى'),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'price_high',
                          child: Text(
                            tr('Price: High to Low', 'السعر: من الأعلى للأقل'),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _sortBy = val);
                      },
                    ),
                    TextButton(
                      onPressed: _resetAllFilters,
                      child: Text(
                        tr('Reset', 'إعادة ضبط'),
                        style: const TextStyle(
                          color: _terracotta,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Active filter summary header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  tr(
                    '${results.length} matching listings',
                    '${results.length} عقار مطابق للبحث',
                  ),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                  ),
                ),
              ),
              if (selectedGovName != null || selectedAreaName != null)
                Text(
                  [
                    if (selectedGovName != null) selectedGovName,
                    if (selectedAreaName != null) selectedAreaName,
                  ].join(' • '),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _terracotta,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          if (results.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _borderSoft),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.search_off_rounded,
                    color: _terracotta,
                    size: 38,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _allListings.isEmpty
                        ? tr(
                            'Filters are ready. Connect a published listings feed or pass initialListings to browse items.',
                            'الفلاتر جاهزة ومتصلة بالمحافظات والمناطق والتصنيفات؛ مرّر قائمة العقارات المنشورة (initialListings) أو اربط الـ feed لعرضها.',
                          )
                        : tr(
                            'No listings match your selected filters.',
                            'لا توجد عقارات مطابقة للفلاتر المختارة.',
                          ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _mutedSlate,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _resetAllFilters,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _navy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(tr('Clear Filters', 'مسح الفلاتر')),
                  ),
                ],
              ),
            )
          else
            ...results.map((item) {
              final isSaved = _savedIds.contains(item.id);
              final coverUrl = item.photos.isNotEmpty
                  ? item.photos.first.url
                  : null;
              final locText = <String>[
                if (item.area?.name.isNotEmpty == true) item.area!.name,
                if (item.governorate?.name.isNotEmpty == true)
                  item.governorate!.name,
              ].join('، ');

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _borderSoft),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PropertyDetailsScreen(
                          listingId: item.id,
                          title: item.title ?? 'Listing #${item.id}',
                          location: locText,
                          pricePerNight:
                              item.nightlyPrice?.toStringAsFixed(0) ?? '0',
                        ),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadiusDirectional.only(
                          topStart: Radius.circular(18),
                          bottomStart: Radius.circular(18),
                        ),
                        child: Container(
                          width: 106,
                          height: 102,
                          color: _bgWarm,
                          child: coverUrl != null && coverUrl.isNotEmpty
                              ? Image.network(
                                  coverUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.apartment_rounded,
                                    color: _navy,
                                    size: 32,
                                  ),
                                )
                              : const Icon(
                                  Icons.apartment_rounded,
                                  color: _navy,
                                  size: 32,
                                ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title ?? 'Listing #${item.id}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: _navy,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () {
                                      setState(() {
                                        if (isSaved) {
                                          _savedIds.remove(item.id);
                                          _showSnack(
                                            tr(
                                              'Removed from saved',
                                              'تمت الإزالة من المحفوظات',
                                            ),
                                          );
                                        } else {
                                          _savedIds.add(item.id);
                                          _showSnack(
                                            tr(
                                              'Saved to favorites',
                                              'تم الحفظ في المفضلة',
                                            ),
                                          );
                                        }
                                      });
                                    },
                                    icon: Icon(
                                      isSaved
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      color: isSaved
                                          ? _terracotta
                                          : _mutedSlate,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                              if (locText.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  locText,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _mutedSlate,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                item.nightlyPrice != null
                                    ? tr(
                                        '${item.currency} ${item.nightlyPrice!.toStringAsFixed(0)} / night',
                                        '${item.nightlyPrice!.toStringAsFixed(0)} ج.م / ليلة',
                                      )
                                    : tr('Price on request', 'السعر عند الطلب'),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: _terracotta,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
