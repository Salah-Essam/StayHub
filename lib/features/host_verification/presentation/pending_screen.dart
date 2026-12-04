import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:stayhub/features/auth/data/auth_service.dart';
import 'package:stayhub/features/host_dashboard/presentation/host_dashboard_screen.dart';
import 'package:stayhub/features/host_verification/presentation/host_verification_form_screen.dart';

class PendingScreen extends StatefulWidget {
  final String? accessToken;

  const PendingScreen({super.key, this.accessToken});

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

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('الحالة الحالية: $status')));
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حالة التوثيق'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(
              Icons.hourglass_top_rounded,
              size: 80,
              color: Colors.orange,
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
              style: TextStyle(color: Colors.grey, height: 1.5),
            ),
            const SizedBox(height: 32),
            OutlinedButton.icon(
              onPressed: _isRefreshing ? null : _refreshStatus,
              icon: _isRefreshing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
              label: const Text('تحديث الحالة'),
            ),
          ],
        ),
      ),
    );
  }
}
