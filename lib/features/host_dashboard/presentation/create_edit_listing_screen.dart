import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';

class CreateEditListingScreen extends StatefulWidget {
  final String? existingTitle;
  final String? existingPrice;

  const CreateEditListingScreen({
    super.key,
    this.existingTitle,
    this.existingPrice,
  });

  @override
  State<CreateEditListingScreen> createState() =>
      _CreateEditListingScreenState();
}

class _CreateEditListingScreenState extends State<CreateEditListingScreen> {
  int _currentStep = 0;
  late TextEditingController _titleController;
  final _descController = TextEditingController();
  late TextEditingController _priceController;
  int _typeIndex = 1;
  bool _hasLowQualityPhotoAlert = false;
  bool _showPricingAgentAlert = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.existingTitle ?? '');
    _priceController = TextEditingController(text: widget.existingPrice ?? '');
  }

  void _checkPriceWithAiAgent(String val) {
    final price = double.tryParse(val.replaceAll(',', '')) ?? 0;
    setState(() {
      _showPricingAgentAlert = price > 3000;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;
    final types = [
      tr('Apartment', 'شقة'),
      tr('Chalet', 'شاليه'),
      tr('Villa', 'فيلا'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingTitle == null
            ? tr('Create New Listing', 'إضافة عقار جديد')
            : tr('Edit Listing', 'تعديل بيانات العقار')),
        actions: const [LanguageToggleButton()],
      ),
      body: Stepper(
        currentStep: _currentStep,
        onStepContinue: () {
          if (_currentStep < 2) {
            setState(() => _currentStep++);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(tr('Property saved and submitted for review!',
                    'تم حفظ العقار وإرساله للمراجعة بنجاح!')),
                backgroundColor: Colors.green,
              ),
            );
            Navigator.pop(context);
          }
        },
        onStepCancel: () {
          if (_currentStep > 0) {
            setState(() => _currentStep--);
          }
        },
        steps: [
          // Step 1: Property Details
          Step(
            title: Text(tr('Property Details', 'تفاصيل العقار')),
            isActive: _currentStep >= 0,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: tr('Listing Title', 'عنوان الإعلان'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _descController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: tr('Property Description', 'وصف العقار'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  value: _typeIndex,
                  decoration: InputDecoration(
                    labelText: tr('Property Type', 'نوع العقار'),
                    border: const OutlineInputBorder(),
                  ),
                  items: List.generate(
                    types.length,
                    (idx) => DropdownMenuItem(
                      value: idx,
                      child: Text(types[idx]),
                    ),
                  ),
                  onChanged: (val) => setState(() => _typeIndex = val!),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(label: Text(tr('2 Bedrooms', '2 غرف نوم'))),
                    Chip(label: Text(tr('Wi-Fi', 'واي فاي'))),
                    Chip(label: Text(tr('A/C', 'تكييف'))),
                  ],
                ),
              ],
            ),
          ),

          // Step 2: Property Photos + AI Quality Warning
          Step(
            title: Text(tr('Property Photos (AI Quality Check)',
                'صور العقار (فحص الجودة بالذكاء الاصطناعي)')),
            isActive: _currentStep >= 1,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          setState(() => _hasLowQualityPhotoAlert = false);
                        },
                        icon: const Icon(Icons.add_a_photo),
                        label: Text(tr('Upload Clear Photos', 'رفع صور واضحة')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          setState(() => _hasLowQualityPhotoAlert = true);
                        },
                        icon: const Icon(Icons.warning_amber,
                            color: Colors.orange),
                        label: Text(tr('Simulate Blurry Photo', 'محاكاة صورة سيئة')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_hasLowQualityPhotoAlert)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      border: Border.all(color: Colors.orange),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome, color: Colors.orange),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tr(
                              'AI Alert: The uploaded photo is low-resolution or blurry. Please upload a clearer photo to boost bookings.',
                              'تنبيه الذكاء الاصطناعي: الصورة المرفوعة منخفضة الدقة أو مظلمة. يُنصح برفع صورة أوضح لزيادة فرص الحجز.',
                            ),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Step 3: Pricing & AI Pricing Negotiation Agent
          Step(
            title: Text(tr('Pricing & AI Negotiation Agent',
                'التسعير ووكيل الذكاء الاصطناعي')),
            isActive: _currentStep >= 2,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.teal.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.insights, color: Colors.teal),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr(
                            'AI Market Suggestion: Similar listings in your area average 2,100 - 2,400 EGP / night.',
                            'اقتراح السوق الذكي: متوسط أسعار العقارات المشابهة في منطقتك هو 2,100 - 2,400 ج.م / ليلة.',
                          ),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  onChanged: _checkPriceWithAiAgent,
                  decoration: InputDecoration(
                    labelText: tr('Nightly Rate (EGP)', 'السعر لليلة الواحدة (ج.م)'),
                    hintText: tr('Try entering 4000 to trigger AI agent',
                        'جرب إدخال 4000 لتفعيل وكيل التفاوض'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: tr('Extra Fees (Cleaning / Service)',
                        'الرسوم الإضافية (تنظيف / خدمات)'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                // Pricing Negotiation Agent Window
                if (_showPricingAgentAlert)
                  Card(
                    color: Colors.amber.shade50,
                    shape: RoundedRectangleBorder(
                      side: BorderSide(color: Colors.amber.shade700),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.support_agent,
                                  color: Colors.amber),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  tr('Pricing Negotiation Agent',
                                      'وكيل تفاوض الأسعار (Pricing Agent)'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            tr(
                              'Your price is 45% above the local market average, which may reduce bookings. We suggest setting it to 2,350 EGP for higher occupancy.',
                              'السعر الذي أدخلته أعلى بنسبة 45% من متوسط السوق، مما قد يقلل الحجوزات. نقترح ضبطه عند 2,350 ج.م لزيادة نسبة الإشغال.',
                            ),
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _priceController.text = '2350';
                                _showPricingAgentAlert = false;
                              });
                            },
                            child: Text(tr('Accept Suggested Price (2,350 EGP)',
                                'قبول السعر المقترح (2,350 ج.م)')),
                          ),
                        ],
                      ),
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
