import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/features/ai_chatbot/presentation/ai_chatbot_widget.dart';
import 'package:stayhub/features/booking/presentation/checkout_screen.dart';

class PropertyDetailsScreen extends StatelessWidget {
  final String title;
  final String location;
  final String pricePerNight;

  const PropertyDetailsScreen({
    super.key,
    required this.title,
    required this.location,
    required this.pricePerNight,
  });

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Property Details', 'تفاصيل العقار')),
        actions: const [LanguageToggleButton()],
      ),
      floatingActionButton: const AiChatbotFloatingButton(),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade300)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('$pricePerNight EGP / night', '$pricePerNight ج.م / ليلة'),
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal),
                ),
                Text(tr('Includes taxes & fees', 'شامل الضرائب والرسوم'),
                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CheckoutScreen(
                      propertyTitle: title,
                      pricePerNight: pricePerNight,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: Text(tr('Book Now', 'احجز الآن')),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. High-Res Photo Gallery Placeholder
            SizedBox(
              height: 180,
              child: PageView.builder(
                itemCount: 3,
                itemBuilder: (context, idx) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.photo_library_outlined,
                            size: 45, color: Colors.grey),
                        Text(tr('[Property Photo ${idx + 1} of 3]',
                            '[صورة العقار ${idx + 1} من 3]')),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Title & Location
            Text(title,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.location_on, size: 16, color: Colors.teal),
                const SizedBox(width: 4),
                Text(location),
              ],
            ),
            const Divider(height: 24),

            // 2. Key Info (Capacity, Rooms, Amenities, Map Location)
            Text(tr('Key Info & Amenities', 'المواصفات الأساسية والمرافق'),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text(tr('6 Guests', '6 ضيوف'))),
                Chip(label: Text(tr('3 Bedrooms', '3 غرف نوم'))),
                Chip(label: Text(tr('2 Bathrooms', '2 حمام'))),
                Chip(label: Text(tr('Free Wi-Fi', 'واي فاي مجاني'))),
                Chip(label: Text(tr('Air Conditioning', 'تكييف'))),
                Chip(label: Text(tr('Swimming Pool', 'مسبح'))),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 90,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.pin_drop, color: Colors.teal),
                    const SizedBox(width: 8),
                    Text(tr('[Map Location Preview]', '[معاينة الموقع على الخريطة]')),
                  ],
                ),
              ),
            ),
            const Divider(height: 24),

            // 3. Pricing Breakdown
            Text(tr('Pricing Breakdown', 'تفاصيل الأسعار'),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(tr('Nightly Rate', 'سعر الليلة الواحدة')),
                        Text(tr('$pricePerNight EGP', '$pricePerNight ج.م')),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(tr('Cleaning Fee', 'رسوم التنظيف الإضافية')),
                        Text(tr('250 EGP', '250 ج.م')),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(tr('Service Tax (14%)', 'ضريبة الخدمات (14%)')),
                        Text(tr('350 EGP', '350 ج.م')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 24),

            // 4. Cancellation Policies, House Rules & Host Info
            Text(tr('Cancellation Policy & House Rules', 'سياسات الإلغاء وقواعد البيت'),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(tr('• Free cancellation up to 48 hours before check-in.',
                '• إلغاء مجاني قبل موعد الوصول بـ 48 ساعة.')),
            Text(tr('• Check-in: 2:00 PM | Check-out: 12:00 PM.',
                '• تسجيل الدخول: 2:00 ظهراً | المغادرة: 12:00 ظهراً.')),
            Text(tr('• No smoking or parties allowed.',
                '• ممنوع التدخين أو إقامة الحفلات.')),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(tr('Host: Ahmed Mahmoud (Verified Host ✓)',
                  'المضيف: أحمد محمود (مضيف موثق ✓)')),
              subtitle: Text(tr('Response rate: Within 1 hour',
                  'معدل الاستجابة: خلال ساعة')),
            ),
            const Divider(height: 24),

            // 5. Guest Reviews & Similar Properties
            Text(tr('Guest Reviews (4.8 ★)', 'تقييمات الضيوف السابقين (4.8 ★)'),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                title: Text(tr('Sara Ali • ★★★★★', 'سارة علي • ★★★★★')),
                subtitle: Text(tr('Very clean place and great location, highly recommended.',
                    'المكان نظيف جداً والموقع ممتاز، أنصح به.')),
              ),
            ),
            const SizedBox(height: 16),
            Text(tr('Similar Recommended Properties', 'عقارات مشابهة مقترحة'),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SizedBox(
              height: 90,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 3,
                itemBuilder: (context, idx) => Container(
                  width: 185,
                  margin: const EdgeInsetsDirectional.only(end: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.white,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(tr('Similar Property #${idx + 1}',
                          'عقار مشابه #${idx + 1}'),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(tr('1,900 EGP / night', '1,900 ج.م / ليلة'),
                          style: const TextStyle(
                              color: Colors.teal, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
