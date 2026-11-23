import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/features/admin/presentation/admin_panel_screen.dart';
import 'package:stayhub/features/ai_chatbot/presentation/ai_chatbot_widget.dart';
import 'package:stayhub/features/auth/presentation/login_screen.dart';
import 'package:stayhub/features/host_dashboard/presentation/host_dashboard_screen.dart';
import 'package:stayhub/features/host_verification/presentation/host_verification_form_screen.dart';
import 'package:stayhub/features/listings/presentation/property_details_screen.dart';
import 'package:stayhub/features/listings/presentation/search_results_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _locationController = TextEditingController();
  bool _altDates = false;
  int _guestsCount = 2;

  void _handleSwitchToHosting(BuildContext context) {
    final tr = AppLocaleController.tr;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Host Mode (Wireframe Navigation)', 'وضع المضيف (تنقل تجريبي)')),
        content: Text(tr('Choose host verification state to simulate:', 'اختر الحالة لمحاكاة الانتقال:')),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const HostVerificationFormScreen(),
                ),
              );
            },
            child: Text(tr('Unverified -> KYC Screen', 'غير موثق -> صفحة KYC')),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const HostDashboardScreen(),
                ),
              );
            },
            child: Text(tr('Verified -> Host Dashboard', 'موثق -> لوحة تحكم المضيف')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;

    final List<Map<String, dynamic>> categories = [
      {'title': tr('Beaches', 'شواطئ'), 'icon': Icons.beach_access},
      {'title': tr('Weekend Getaways', 'عطلات نهاية الأسبوع'), 'icon': Icons.weekend},
      {'title': tr('City Stays', 'إقامات المدن'), 'icon': Icons.location_city},
      {'title': tr('Luxury', 'الفخامة'), 'icon': Icons.diamond_outlined},
    ];

    final List<Map<String, String>> featuredProperties = [
      {
        'title': tr('Beachfront Chalet - North Coast', 'شاليه بإطلالة مباشرة على البحر - الساحل الشمالي'),
        'location': tr('North Coast, Egypt', 'الساحل الشمالي، مصر'),
        'price': '2,500',
        'type': tr('Chalet', 'شاليه'),
      },
      {
        'title': tr('Modern Apartment in Zamalek', 'شقة مودرن في قلب الزمالك'),
        'location': tr('Cairo, Egypt', 'القاهرة، مصر'),
        'price': '1,400',
        'type': tr('Apartment', 'شقة'),
      },
      {
        'title': tr('Private Villa with Pool - El Gouna', 'فيلا خاصة بمسبح وحديقة - الجونة'),
        'location': tr('Hurghada, Egypt', 'الغردقة، مصر'),
        'price': '4,800',
        'type': tr('Villa', 'فيلا'),
      },
    ];

    final selectedDates = _altDates
        ? tr('Nov 25 - Nov 28', '25 نوفمبر - 28 نوفمبر')
        : tr('Nov 20 - Nov 23', '20 نوفمبر - 23 نوفمبر');

    return Scaffold(
      appBar: AppBar(
        title: const Text('StayHub'),
        actions: [
          const LanguageToggleButton(),
          TextButton.icon(
            onPressed: () => _handleSwitchToHosting(context),
            icon: const Icon(Icons.storefront, color: Colors.teal, size: 18),
            label: Text(tr('Host Mode', 'وضع المضيف')),
          ),
          IconButton(
            tooltip: tr('Login', 'تسجيل الدخول'),
            icon: const Icon(Icons.person_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Colors.teal),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text('StayHub Wireframes',
                      style: TextStyle(color: Colors.white, fontSize: 20)),
                  Text(
                    tr('Quick Navigation Across All Screens', 'التنقل السريع بين جميع الشاشات'),
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: Text(tr('1. Home Page', '1. الصفحة الرئيسية (Home)')),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.search),
              title: Text(tr('2. Search Results & Filters', '2. نتائج البحث والفلترة')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const SearchResultsScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.verified_user),
              title: Text(tr('3. Host KYC Verification', '3. توثيق هوية المضيف (KYC)')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const HostVerificationFormScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: Text(tr('4. Host Dashboard', '4. لوحة تحكم المضيف')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const HostDashboardScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.admin_panel_settings),
              title: Text(tr('5. Admin Panel', '5. لوحة تحكم المشرف')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminPanelScreen()),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.language, color: Colors.teal),
              title: Text(tr('Switch to Arabic (العربية)', 'التبديل إلى الإنجليزية (English)')),
              onTap: () {
                AppLocaleController.toggleLanguage();
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
      floatingActionButton: const AiChatbotFloatingButton(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Quick Search Bar (Location, Dates, Guests)
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade300),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    TextField(
                      controller: _locationController,
                      decoration: InputDecoration(
                        labelText: tr('Location / Destination', 'المنطقة / الوجهة'),
                        hintText: tr('e.g. North Coast, Cairo...', 'مثال: الساحل الشمالي، القاهرة...'),
                        prefixIcon: const Icon(Icons.location_on_outlined),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              setState(() {
                                _altDates = !_altDates;
                              });
                            },
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: Text(selectedDates,
                                style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              setState(() {
                                _guestsCount = (_guestsCount % 6) + 1;
                              });
                            },
                            icon: const Icon(Icons.people_outline, size: 16),
                            label: Text(
                              tr('$_guestsCount Guests', '$_guestsCount ضيوف'),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SearchResultsScreen(
                                initialQuery: _locationController.text.isEmpty
                                    ? null
                                    : _locationController.text,
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.search),
                        label: Text(tr('Search Properties', 'بحث عن عقار')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Property Categories
            Text(
              tr('Browse by Category', 'تصفح حسب الفئة'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 85,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  return InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              SearchResultsScreen(initialCategory: cat['title']),
                        ),
                      );
                    },
                    child: Container(
                      width: 125,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(cat['icon'], color: Colors.teal),
                          const SizedBox(height: 6),
                          Text(
                            cat['title'],
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // Featured & Recommended Properties
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr('Featured & Recommended', 'العقارات المميزة والمقترحة'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SearchResultsScreen()),
                    );
                  },
                  child: Text(tr('View All', 'عرض الكل')),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: featuredProperties.length,
              itemBuilder: (context, index) {
                final prop = featuredProperties[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PropertyDetailsScreen(
                            title: prop['title']!,
                            location: prop['location']!,
                            pricePerNight: prop['price']!,
                          ),
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 130,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(12),
                            ),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.image_outlined,
                                    size: 40, color: Colors.grey),
                                Text(
                                  tr('[Property Image]', '[صورة العقار]'),
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                prop['title']!,
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${prop['location']} • ${prop['type']}',
                                style: TextStyle(
                                    color: Colors.grey.shade600, fontSize: 13),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                tr('${prop['price']} EGP / night', '${prop['price']} ج.م / ليلة'),
                                style: const TextStyle(
                                  color: Colors.teal,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }
}
