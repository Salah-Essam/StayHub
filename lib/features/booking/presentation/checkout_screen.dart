import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';

class CheckoutScreen extends StatefulWidget {
  final String propertyTitle;
  final String pricePerNight;

  const CheckoutScreen({
    super.key,
    required this.propertyTitle,
    required this.pricePerNight,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _paymentMethod = 'card';

  void _confirmBooking() {
    final tr = AppLocaleController.tr;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green),
            const SizedBox(width: 8),
            Expanded(
              child: Text(tr('Booking Confirmed Instantly!', 'تم تأكيد الحجز فوراً!')),
            ),
          ],
        ),
        content: Text(
          tr(
            'Your booking at "${widget.propertyTitle}" is confirmed. Booking ID: #SH-9042',
            'تم تأكيد حجزك في "${widget.propertyTitle}" بنجاح. رقم الحجز: #SH-9042',
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.popUntil(context, (route) => route.isFirst);
            },
            child: Text(tr('Back to Home', 'العودة للرئيسية')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Checkout & Payment', 'الدفع وإتمام الحجز')),
        actions: const [LanguageToggleButton()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Booking Summary
            Text(tr('Booking Summary', 'ملخص الحجز'),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.propertyTitle,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(tr('Dates: Nov 20 - Nov 23 (3 Nights)',
                        'التواريخ: 20 نوفمبر - 23 نوفمبر (3 ليالٍ)')),
                    Text(tr('Guests: 2 Guests', 'عدد الضيوف: 2 ضيوف')),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(tr('Total Amount:', 'الإجمالي النهائي:'),
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                          tr('${widget.pricePerNight} × 3 + fees = 7,800 EGP',
                              '${widget.pricePerNight} × 3 + رسوم = 7,800 ج.م'),
                          style: const TextStyle(
                              color: Colors.teal, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 2. Secure Payment Details
            Text(tr('Secure Payment Details', 'بيانات الدفع الآمن'),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            RadioListTile(
              title: Text(tr('Credit / Debit Card (Visa / MasterCard)',
                  'بطاقة بنكية (Visa / MasterCard)')),
              value: 'card',
              groupValue: _paymentMethod,
              onChanged: (val) => setState(() => _paymentMethod = val!),
            ),
            if (_paymentMethod == 'card') ...[
              TextField(
                decoration: InputDecoration(
                  labelText: tr('Card Number', 'رقم البطاقة'),
                  hintText: 'XXXX XXXX XXXX XXXX',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        labelText: tr('Expiry Date (MM/YY)', 'تاريخ الانتهاء (MM/YY)'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        labelText: 'CVV',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _confirmBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                ),
                child: Text(tr('Confirm Payment & Instant Booking',
                    'تأكيد الدفع والحجز الفوري')),
              ),
            ),
            const Divider(height: 32),

            // 3. Direct Host Contact Option (Call or WhatsApp)
            Text(tr('Or contact the host directly to arrange',
                'أو تواصل مباشرة مع المضيف للترتيب'),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(tr('Calling Host: +20 101 234 5678',
                                'جاري الاتصال بالمضيف: 01012345678'))),
                      );
                    },
                    icon: const Icon(Icons.phone),
                    label: Text(tr('Phone Call', 'اتصال هاتفي')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(tr('Opening WhatsApp chat with host...',
                                'فتح محادثة واتساب مع المضيف...'))),
                      );
                    },
                    icon: const Icon(Icons.chat, color: Colors.green),
                    label: Text(tr('WhatsApp', 'واتساب')),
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
