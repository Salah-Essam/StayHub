import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/features/ai_chatbot/presentation/ai_chatbot_widget.dart';
import 'package:stayhub/features/listings/presentation/property_details_screen.dart';

class SearchResultsScreen extends StatefulWidget {
  final String? initialQuery;
  final String? initialCategory;

  const SearchResultsScreen({
    super.key,
    this.initialQuery,
    this.initialCategory,
  });

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  bool _isMapView = false;
  int _sortIndex = 0;
  int _typeIndex = 0;
  RangeValues _priceRange = const RangeValues(500, 5000);
  int _bedrooms = 1;
  final List<int> _selectedAmenities = [];

  void _openFiltersSheet() {
    final tr = AppLocaleController.tr;
    final types = [
      tr('All', 'الكل'),
      tr('Apartment', 'شقة'),
      tr('Chalet', 'شاليه'),
      tr('Villa', 'فيلا'),
    ];
    final amenities = [
      tr('Wi-Fi', 'واي فاي'),
      tr('Pool', 'مسبح'),
      tr('Air Conditioning', 'تكييف'),
      tr('Parking', 'موقف سيارات'),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Advanced Search Filters', 'فلاتر البحث المتقدمة'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Divider(),
                  Text(tr('Price Range (EGP / night)', 'نطاق السعر (ج.م / ليلة)')),
                  RangeSlider(
                    values: _priceRange,
                    min: 300,
                    max: 10000,
                    divisions: 20,
                    labels: RangeLabels(
                      '${_priceRange.start.round()}',
                      '${_priceRange.end.round()}',
                    ),
                    onChanged: (val) {
                      setModalState(() => _priceRange = val);
                      setState(() {});
                    },
                  ),
                  Text(tr('Property Type', 'نوع العقار')),
                  Wrap(
                    spacing: 8,
                    children: List.generate(types.length, (idx) {
                      return ChoiceChip(
                        label: Text(types[idx]),
                        selected: _typeIndex == idx,
                        onSelected: (_) {
                          setModalState(() => _typeIndex = idx);
                          setState(() {});
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(tr('Minimum Bedrooms:', 'الحد الأدنى لغرف النوم:')),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              if (_bedrooms > 1) {
                                setModalState(() => _bedrooms--);
                                setState(() {});
                              }
                            },
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('$_bedrooms'),
                          IconButton(
                            onPressed: () {
                              setModalState(() => _bedrooms++);
                              setState(() {});
                            },
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Text(tr('Amenities', 'المرافق')),
                  Wrap(
                    spacing: 8,
                    children: List.generate(amenities.length, (idx) {
                      final isSelected = _selectedAmenities.contains(idx);
                      return FilterChip(
                        label: Text(amenities[idx]),
                        selected: isSelected,
                        onSelected: (val) {
                          setModalState(() {
                            val
                                ? _selectedAmenities.add(idx)
                                : _selectedAmenities.remove(idx);
                          });
                          setState(() {});
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(tr('Apply Filters', 'تطبيق الفلاتر')),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;

    final List<String> sortOptions = [
      tr('Most Recommended', 'الأكثر موصى به'),
      tr('Most Viewed', 'الأكثر مشاهدة'),
      tr('Lowest Price', 'الأقل سعراً'),
      tr('Highest Price', 'الأعلى سعراً'),
      tr('Newest', 'الأحدث'),
    ];

    final List<Map<String, String>> results = [
      {
        'title': tr('First-Row Beach Chalet', 'شاليه صف أول على البحر'),
        'location': tr('North Coast', 'الساحل الشمالي'),
        'type': tr('Chalet', 'شاليه'),
        'price': '2,200',
        'specs': tr('3 Beds • 2 Baths • 6 Guests', '3 غرف • 2 حمام • 6 ضيوف'),
      },
      {
        'title': tr('Modern Serviced Apartment', 'شقة فندقية حديثة'),
        'location': tr('Cairo - New Cairo', 'القاهرة - التجمع'),
        'type': tr('Apartment', 'شقة'),
        'price': '1,100',
        'specs': tr('2 Beds • 1 Bath • 4 Guests', '2 غرف • 1 حمام • 4 ضيوف'),
      },
      {
        'title': tr('Villa with Private Pool', 'فيلا بمسبح خاص'),
        'location': tr('Sheikh Zayed', 'الشيخ زايد'),
        'type': tr('Villa', 'فيلا'),
        'price': '4,500',
        'specs': tr('4 Beds • 3 Baths • 8 Guests', '4 غرف • 3 حمام • 8 ضيوف'),
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initialCategory ??
            widget.initialQuery ??
            tr('Search Results', 'نتائج البحث')),
        actions: [
          const LanguageToggleButton(),
          IconButton(
            tooltip: _isMapView
                ? tr('List View', 'عرض القائمة')
                : tr('Map View', 'عرض الخريطة'),
            icon: Icon(_isMapView ? Icons.list : Icons.map_outlined),
            onPressed: () => setState(() => _isMapView = !_isMapView),
          ),
        ],
      ),
      floatingActionButton: const AiChatbotFloatingButton(),
      body: Column(
        children: [
          // Filter, Sort, and Map Toggle Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: Colors.white,
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _openFiltersSheet,
                  icon: const Icon(Icons.tune, size: 18),
                  label: Text(tr('Filters', 'فلاتر')),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _sortIndex,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(horizontal: 10),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: List.generate(
                      sortOptions.length,
                      (idx) => DropdownMenuItem(
                        value: idx,
                        child: Text(sortOptions[idx]),
                      ),
                    ),
                    onChanged: (val) {
                      if (val != null) setState(() => _sortIndex = val);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  onPressed: () => setState(() => _isMapView = !_isMapView),
                  icon: Icon(_isMapView ? Icons.view_list : Icons.map),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Main View: Interactive Map Placeholder or List View
          Expanded(
            child: _isMapView
                ? Center(
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50,
                        border: Border.all(color: Colors.teal),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.map, size: 64, color: Colors.teal),
                          const SizedBox(height: 12),
                          Text(
                            tr('[Interactive Map View]', '[واجهة الخريطة التفاعلية - Map View]'),
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(tr('Property price pins appear on the map here',
                              'تظهر هنا دبابيس الأسعار على الخريطة')),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PropertyDetailsScreen(
                                    title: results[0]['title']!,
                                    location: results[0]['location']!,
                                    pricePerNight: results[0]['price']!,
                                  ),
                                ),
                              );
                            },
                            child: Text(tr('Open Selected Map Property',
                                'فتح عقار مختار من الخريطة')),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final item = results[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: Container(
                            width: 70,
                            height: 70,
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.home_work_outlined),
                          ),
                          title: Text(item['title']!,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${item['location']} • ${item['type']}'),
                              Text(item['specs']!,
                                  style: const TextStyle(fontSize: 12)),
                              const SizedBox(height: 4),
                              Text(
                                tr('${item['price']} EGP / night',
                                    '${item['price']} ج.م / ليلة'),
                                style: const TextStyle(
                                    color: Colors.teal,
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PropertyDetailsScreen(
                                  title: item['title']!,
                                  location: item['location']!,
                                  pricePerNight: item['price']!,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
