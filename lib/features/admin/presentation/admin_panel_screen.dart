import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/features/host_verification/presentation/admin_verification_detail_screen.dart';

class AdminPanelScreen extends StatelessWidget {
  const AdminPanelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('Admin Panel', 'لوحة تحكم المشرف')),
          actions: const [LanguageToggleButton()],
          bottom: TabBar(
            tabs: [
              Tab(text: tr('KYC Verifications (2)', 'طلبات توثيق KYC (2)')),
              Tab(text: tr('AI Flagged Listings (2)', 'إعلانات مشبوهة AI (2)')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Host KYC Verification Requests
            ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(tr('Ahmed Mohamed', 'أحمد محمد')),
                    subtitle: Text(tr('Auto Face Match: 94% (MATCH)',
                        'مطابقة الوجه التلقائية: 94% (MATCH)')),
                    trailing: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const AdminVerificationDetailScreen(
                              verificationId: 'req_001',
                            ),
                          ),
                        );
                      },
                      child: Text(tr('Review', 'مراجعة')),
                    ),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(tr('Mona Saeed', 'منى سعيد')),
                    subtitle: Text(tr('Auto Face Match: 88% (MATCH)',
                        'مطابقة الوجه التلقائية: 88% (MATCH)')),
                    trailing: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const AdminVerificationDetailScreen(
                              verificationId: 'req_002',
                            ),
                          ),
                        );
                      },
                      child: Text(tr('Review', 'مراجعة')),
                    ),
                  ),
                ),
              ],
            ),

            // Tab 2: Suspicious Listings (Fake Listing Detection / Photo Quality)
            ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                tr('Luxury Villa North Coast - 300 EGP',
                                    'فيلا فاخرة بالساحل - 300 ج.م'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            Chip(
                              label: Text(
                                tr('AI Flag: Unrealistic Price',
                                    'تنبيه AI: سعر غير منطقي'),
                                style: const TextStyle(fontSize: 11),
                              ),
                              backgroundColor: const Color(0xFFFFEBEE),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(tr(
                          'Reason: Duplicate stock photos detected + suspiciously low price.',
                          'السبب: اكتشاف صور مكررة من الإنترنت + سعر منخفض بشكل مريب.',
                        )),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(tr(
                                          'Suspicious listing rejected',
                                          'تم رفض الإعلان المشبوه'))),
                                );
                              },
                              child: Text(tr('Reject & Ban', 'رفض وحظر'),
                                  style: const TextStyle(color: Colors.red)),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(tr('Listing approved',
                                          'تمت الموافقة على الإعلان'))),
                                );
                              },
                              child: Text(tr('Approve & Publish', 'موافقة ونشر')),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                tr('Alexandria Apartment - Raml Station',
                                    'شقة الإسكندرية - محطة الرمل'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            Chip(
                              label: Text(
                                tr('AI Flag: Low Photo Quality',
                                    'تنبيه AI: جودة صور ضعيفة'),
                                style: const TextStyle(fontSize: 11),
                              ),
                              backgroundColor: const Color(0xFFFFF3E0),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(tr(
                          'Reason: Uploaded photos are blurry and require re-upload.',
                          'السبب: الصور المرفوعة غير واضحة وتحتاج إعادة رفع.',
                        )),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(tr('Listing rejected',
                                          'تم رفض الإعلان'))),
                                );
                              },
                              child: Text(tr('Reject', 'رفض'),
                                  style: const TextStyle(color: Colors.red)),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(tr('Listing approved',
                                          'تمت الموافقة على الإعلان'))),
                                );
                              },
                              child: Text(tr('Approve', 'موافقة')),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
