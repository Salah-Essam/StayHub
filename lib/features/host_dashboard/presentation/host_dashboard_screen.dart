import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/features/ai_chatbot/presentation/ai_chatbot_widget.dart';
import 'package:stayhub/features/host_dashboard/presentation/create_edit_listing_screen.dart';

class HostDashboardScreen extends StatefulWidget {
  const HostDashboardScreen({super.key});

  @override
  State<HostDashboardScreen> createState() => _HostDashboardScreenState();
}

class _HostDashboardScreenState extends State<HostDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;

    final List<Map<String, dynamic>> myListings = [
      {
        'title': tr('North Coast Chalet - Marina 5', 'شاليه الساحل الشمالي - مارينا 5'),
        'price': '2,500',
        'status': tr('Approved', 'مقبولة'),
        'statusColor': Colors.green,
      },
      {
        'title': tr('Maadi Apartment - Degla', 'شقة المعادي - دجلة'),
        'price': '1,200',
        'status': tr('Pending Review', 'قيد المراجعة'),
        'statusColor': Colors.orange,
      },
      {
        'title': tr('Downtown Studio', 'ستوديو وسط البلد'),
        'price': '900',
        'status': tr('Rejected', 'مرفوضة'),
        'statusColor': Colors.red,
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Host Dashboard', 'لوحة تحكم المضيف')),
        actions: [
          const LanguageToggleButton(),
          IconButton(
            tooltip: tr('Add New Property', 'إضافة عقار جديد'),
            icon: const Icon(Icons.add_home_work),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CreateEditListingScreen(),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: const AiChatbotFloatingButton(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Performance & Stats
            Text(tr('Statistics & Performance', 'الإحصائيات والأداء'),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(
              children: [
                _StatCard(
                    title: tr('Total Earnings', 'إجمالي الأرباح'),
                    value: tr('24,500 EGP', '24,500 ج.م')),
                const SizedBox(width: 8),
                _StatCard(
                    title: tr('Upcoming Bookings', 'الحجوزات القادمة'),
                    value: tr('4 Bookings', '4 حجوزات')),
                const SizedBox(width: 8),
                _StatCard(
                    title: tr('Overall Rating', 'التقييم العام'),
                    value: '4.9 ★'),
              ],
            ),
            const SizedBox(height: 20),

            // Current & Upcoming Bookings
            Text(tr('Current & Upcoming Bookings', 'الحجوزات الحالية والقادمة'),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.event_available, color: Colors.teal),
                title: Text(tr('Booking #1024 - Karim Adel', 'حجز #1024 - كريم عادل')),
                subtitle: Text(tr('Marina 5 Chalet • Nov 22 - Nov 25',
                    'شاليه مارينا 5 • 22 - 25 نوفمبر')),
                trailing: Chip(label: Text(tr('Confirmed', 'مؤكد'))),
              ),
            ),
            const SizedBox(height: 20),

            // My Listings & Publishing Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('My Listings', 'عقاراتي (My Listings)'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CreateEditListingScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(tr('Add Listing', 'إضافة عقار')),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: myListings.length,
              itemBuilder: (context, index) {
                final item = myListings[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(item['title'],
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(tr('${item['price']} EGP / night',
                        '${item['price']} ج.م / ليلة')),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (item['statusColor'] as Color)
                                .withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item['status'],
                            style: TextStyle(
                              color: item['statusColor'],
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CreateEditListingScreen(
                                  existingTitle: item['title'],
                                  existingPrice: item['price'],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;

  const _StatCard({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.teal)),
            const SizedBox(height: 4),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
