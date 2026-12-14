import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:stayhub/features/auth/data/auth_service.dart';
import 'package:stayhub/features/host_dashboard/presentation/host_dashboard_screen.dart';
import 'package:stayhub/features/host_verification/presentation/host_verification_form_screen.dart';

class PendingScreen extends StatefulWidget {
  final String? accessToken;
  final Map<String, dynamic>? faceMatchResult;

  const PendingScreen({super.key, this.accessToken, this.faceMatchResult});

  @override
  State<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends State<PendingScreen> {
  bool _isRefreshing = false;

  Future<void> _refreshStatus() async {
    if (widget.accessToken == null || widget.accessToken!.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لا يوجد توكن جلسة نشط للتحقق من الحالة.'),
        ),
      );
      return;
    }

    setState(() => _isRefreshing = true);
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: AuthService.defaultBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          headers: {
            'Authorization': 'Bearer ${widget.accessToken!.trim()}',
            'Accept': 'application/json',
          },
        ),
      );

      final response = await dio.get('/host-verifications/me/status');
      if (!mounted) return;
      setState(() => _isRefreshing = false);

      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};

      final bool canHost = data['canHost'] == true;
      final bool canResubmit = data['canResubmit'] == true;
      final String status = (data['verificationStatus'] ?? 'PENDING')
          .toString();

      if (canHost || status == 'APPROVED') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HostDashboardScreen()),
        );
        return;
      }

      if (canResubmit) {
        final note =
            data['clarificationMessage']?.toString() ??
            data['rejectionReason']?.toString();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HostVerificationFormScreen(
              accessToken: widget.accessToken,
              clarificationMessage: note,
              shouldPrefillFromExisting: true,
            ),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('الحالة الحالية: $status'),
          backgroundColor: Colors.teal,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isRefreshing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AuthService.parseErrorMessage(e)),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Widget? _buildFaceMatchSummary() {
    final fm = widget.faceMatchResult;
    if (fm == null || fm.isEmpty) return null;

    final rawResult = (fm['result'] ?? '').toString().trim().toUpperCase();
    final simValue = fm['similarity'];
    String? percentText;
    if (simValue is num) {
      final ratio = simValue > 1.0 ? simValue / 100.0 : simValue.toDouble();
      percentText = '${(ratio.clamp(0.0, 1.0) * 100).toStringAsFixed(1)}%';
    }

    final isMatch = rawResult == 'MATCH';
    final color = isMatch ? Colors.green.shade700 : Colors.blueGrey.shade700;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        'فحص مطابقة الوجه: ${rawResult.isEmpty ? 'تم التنفيذ' : rawResult}'
        '${percentText != null ? ' ($percentText)' : ''}',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final faceMatchBanner = _buildFaceMatchSummary();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F8),
      appBar: AppBar(
        title: const Text(
          'حالة التوثيق',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.hourglass_top_rounded,
                    size: 60,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'طلبك قيد المراجعة',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'تم إرسال مستنداتك بنجاح، ويقوم فريق العمل بمراجعتها الآن. سنقوم بإشعارك فور إتمام التوثيق.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey,
                    height: 1.5,
                    fontSize: 14,
                  ),
                ),
                if (faceMatchBanner != null) faceMatchBanner,
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _isRefreshing ? null : _refreshStatus,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.teal,
                      side: const BorderSide(color: Colors.teal),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _isRefreshing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.teal,
                            ),
                          )
                        : const Icon(Icons.refresh_rounded),
                    label: const Text(
                      'تحديث الحالة',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
