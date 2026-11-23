import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';

class AiChatbotFloatingButton extends StatelessWidget {
  const AiChatbotFloatingButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: AppLocaleController.localeNotifier,
      builder: (context, _, __) {
        return FloatingActionButton.extended(
          heroTag: 'ai_chatbot_fab',
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              builder: (_) => const AiChatbotSheet(),
            );
          },
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.smart_toy_outlined),
          label: Text(AppLocaleController.tr('StayHub AI', 'مساعد StayHub')),
        );
      },
    );
  }
}

class AiChatbotSheet extends StatefulWidget {
  const AiChatbotSheet({super.key});

  @override
  State<AiChatbotSheet> createState() => _AiChatbotSheetState();
}

class _AiChatbotSheetState extends State<AiChatbotSheet> {
  final TextEditingController _msgController = TextEditingController();
  late List<Map<String, String>> _messages;

  @override
  void initState() {
    super.initState();
    _messages = [
      {
        'sender': 'bot',
        'text': AppLocaleController.tr(
          'Welcome to StayHub AI Assistant (RAG). Ask me about available properties, cancellation policies, or how to become a host!',
          'أهلاً بك في مساعد StayHub الذكي (RAG). اسألني عن العقارات المتاحة، سياسات الإلغاء، أو خطوات التسجيل كمضيف!',
        ),
      },
    ];
  }

  void _sendMessage([String? preset]) {
    final text = preset ?? _msgController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({'sender': 'user', 'text': text});
      _msgController.clear();
      _messages.add({
        'sender': 'bot',
        'text': AppLocaleController.tr(
          'Sample RAG response for: "$text" — You can browse available properties in North Coast or Cairo directly from Search.',
          'رد تجريبي من الـ RAG على: "$text" — يمكنك تصفح العقارات المتاحة في الساحل أو القاهرة مباشرة من البحث.',
        ),
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.65,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 16,
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.smart_toy, color: Colors.teal),
                    const SizedBox(width: 8),
                    Text(
                      tr('AI Assistant (Chatbot)', 'المساعد الذكي (AI Chatbot)'),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    label: Text(tr('What is the cancellation policy?', 'ما هي سياسة الإلغاء؟')),
                    onPressed: () => _sendMessage(
                        tr('What is the cancellation policy?', 'ما هي سياسة الإلغاء؟')),
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    label: Text(tr('Chalets in North Coast', 'شاليهات متاحة في الساحل')),
                    onPressed: () => _sendMessage(
                        tr('Chalets in North Coast', 'شاليهات متاحة في الساحل')),
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    label: Text(tr('How to verify as a host?', 'كيف أوثق حسابي كمضيف؟')),
                    onPressed: () => _sendMessage(
                        tr('How to verify as a host?', 'كيف أوثق حسابي كمضيف؟')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  final isBot = msg['sender'] == 'bot';
                  return Align(
                    alignment: isBot
                        ? AlignmentDirectional.centerStart
                        : AlignmentDirectional.centerEnd,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color:
                            isBot ? Colors.grey.shade200 : Colors.teal.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(msg['text'] ?? ''),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgController,
                      decoration: InputDecoration(
                        hintText: tr('Type your question here...', 'اكتب سؤالك هنا...'),
                        border: const OutlineInputBorder(),
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () => _sendMessage(),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
