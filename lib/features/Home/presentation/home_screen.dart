import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/features/admin/presentation/admin_panel_screen.dart';
import 'package:stayhub/features/ai_chatbot/presentation/ai_chatbot_widget.dart';
import 'package:stayhub/features/auth/data/auth_service.dart';
import 'package:stayhub/features/auth/data/auth_storage.dart';
import 'package:stayhub/features/auth/presentation/login_screen.dart';
import 'package:stayhub/features/host_dashboard/presentation/host_dashboard_screen.dart';
import 'package:stayhub/features/host_verification/presentation/admin_verification_list_screen.dart';
import 'package:stayhub/features/host_verification/presentation/host_verification_form_screen.dart';
import 'package:stayhub/features/host_verification/presentation/pending_screen.dart';
import 'package:stayhub/features/listings/presentation/property_details_screen.dart';
import 'package:stayhub/features/listings/presentation/search_results_screen.dart';

class HomeScreen extends StatefulWidget {
  final String? accessToken;
  final Map<String, dynamic>? currentUser;

  const HomeScreen({super.key, this.accessToken, this.currentUser});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _locationController = TextEditingController();
  bool _altDates = false;
  int _guestsCount = 2;
  bool _isCheckingHostStatus = false;
  bool _compactTableView = false;

  String? _sessionToken;
  Map<String, dynamic>? _sessionUser;
  bool? _isIdentityVerified;
  String? _verificationStatus;
  String? _verificationNote;

  bool get _isLoggedIn =>
      _sessionToken != null && _sessionToken!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _sessionToken = widget.accessToken;
    _sessionUser = widget.currentUser;
    if (_isLoggedIn) {
      _refreshVerificationStatus(silent: true);
    }
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  String _resolveUserRole() {
    final directRole =
        (_sessionUser?['role'] ?? _sessionUser?['userRole'] ?? '')
            .toString()
            .trim()
            .toUpperCase();
    if (directRole.isNotEmpty) {
      return directRole.startsWith('ROLE_')
          ? directRole.substring(5)
          : directRole;
    }

    final token = _sessionToken;
    if (token != null && token.contains('.')) {
      try {
        final parts = token.split('.');
        if (parts.length == 3) {
          final normalized = base64Url.normalize(parts[1]);
          final decoded = utf8.decode(base64Url.decode(normalized));
          final payload = jsonDecode(decoded);
          if (payload is Map<String, dynamic>) {
            final tokenRole = (payload['role'] ?? payload['authorities'] ?? '')
                .toString()
                .toUpperCase();
            if (tokenRole.contains('ADMIN')) return 'ADMIN';
            if (tokenRole.contains('CUSTOMER')) return 'CUSTOMER';
          }
        }
      } catch (_) {}
    }

    return 'CUSTOMER';
  }

  String _formatStatusLabel(String? rawStatus) {
    final tr = AppLocaleController.tr;
    final status = (rawStatus ?? '').trim().toUpperCase();
    switch (status) {
      case 'NOT_SUBMITTED':
        return tr(
          'Not Submitted (NOT_SUBMITTED)',
          'لم يتم رفع بيانات توثيق الهوية بعد (NOT_SUBMITTED)',
        );
      case 'PENDING':
        return tr(
          'Pending Review (PENDING)',
          'قيد المراجعة — لم يأتِ رد بعد (PENDING)',
        );
      case 'APPROVED':
        return tr(
          'Approved / Verified (APPROVED)',
          'تم توثيق الهوية بنجاح (APPROVED)',
        );
      case 'REJECTED':
        return tr('Rejected (REJECTED)', 'تم رفض طلب التوثيق (REJECTED)');
      case 'NEEDS_CLARIFICATION':
        return tr(
          'Needs Clarification (NEEDS_CLARIFICATION)',
          'مطلوب توضيح أو تعديل (NEEDS_CLARIFICATION)',
        );
      default:
        return status.isEmpty ? tr('Unknown Status', 'حالة غير محددة') : status;
    }
  }

  Color _statusColor(String? rawStatus) {
    switch ((rawStatus ?? '').trim().toUpperCase()) {
      case 'APPROVED':
        return Colors.green.shade700;
      case 'PENDING':
        return Colors.orange.shade800;
      case 'REJECTED':
        return Colors.red.shade700;
      case 'NEEDS_CLARIFICATION':
        return Colors.amber.shade900;
      case 'NOT_SUBMITTED':
      default:
        return Colors.teal.shade700;
    }
  }

  Color _statusBgColor(String? rawStatus) {
    switch ((rawStatus ?? '').trim().toUpperCase()) {
      case 'APPROVED':
        return Colors.green.shade50;
      case 'PENDING':
        return Colors.orange.shade50;
      case 'REJECTED':
        return Colors.red.shade50;
      case 'NEEDS_CLARIFICATION':
        return Colors.amber.shade50;
      case 'NOT_SUBMITTED':
      default:
        return Colors.teal.withValues(alpha: 0.08);
    }
  }

  IconData _statusIcon(String? rawStatus) {
    switch ((rawStatus ?? '').trim().toUpperCase()) {
      case 'APPROVED':
        return Icons.verified_rounded;
      case 'PENDING':
        return Icons.hourglass_top_rounded;
      case 'REJECTED':
        return Icons.cancel_outlined;
      case 'NEEDS_CLARIFICATION':
        return Icons.info_outline_rounded;
      case 'NOT_SUBMITTED':
      default:
        return Icons.badge_outlined;
    }
  }

  Widget _buildVerificationStatusBanner(String? status) {
    final color = _statusColor(status);
    final bgColor = _statusBgColor(status);
    final icon = _statusIcon(status);
    final label = _formatStatusLabel(status);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>?> _fetchVerificationStatus({
    bool showLoading = false,
  }) async {
    if (!_isLoggedIn) return null;

    if (showLoading) {
      setState(() => _isCheckingHostStatus = true);
    }

    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: AuthService.defaultBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          headers: {
            'Authorization': 'Bearer $_sessionToken',
            'Accept': 'application/json',
          },
        ),
      );

      final response = await dio.get('/host-verifications/me/status');
      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};

      final bool canHost = data['canHost'] == true;
      final String status = (data['verificationStatus'] ?? '').toString();
      final String? clarification = data['clarificationMessage']?.toString();
      final String? rejection = data['rejectionReason']?.toString();
      final note = (clarification != null && clarification.trim().isNotEmpty)
          ? clarification.trim()
          : (rejection != null && rejection.trim().isNotEmpty)
          ? rejection.trim()
          : null;

      if (mounted) {
        setState(() {
          _isIdentityVerified = canHost || status == 'APPROVED';
          _verificationStatus = status;
          _verificationNote = note;
          if (showLoading) _isCheckingHostStatus = false;
        });
      }

      return data;
    } catch (e) {
      if (mounted) {
        if (showLoading) setState(() => _isCheckingHostStatus = false);
        if (!showLoading) {
          final errMsg = AuthService.parseErrorMessage(
            e,
            fallback: 'تعذر التحقق من حالة الحساب حالياً.',
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errMsg),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
      }
      return null;
    }
  }

  Future<void> _refreshVerificationStatus({bool silent = false}) async {
    await _fetchVerificationStatus(showLoading: !silent);
  }

  void _openVerificationForm({String? note, bool shouldPrefill = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HostVerificationFormScreen(
          accessToken: _sessionToken,
          clarificationMessage: note,
          shouldPrefillFromExisting: shouldPrefill,
        ),
      ),
    ).then((_) {
      if (_isLoggedIn) {
        _refreshVerificationStatus(silent: true);
      }
    });
  }

  void _showRequireLoginDialog(String actionDescription) {
    final tr = AppLocaleController.tr;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          tr('Sign In Required', 'سجل دخول أولاً'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          tr(
            'Please sign in to continue with $actionDescription.',
            'برجاء تسجيل الدخول أولاً حتى تتمكن من $actionDescription.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('Cancel', 'إلغاء')),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
            ),
            child: Text(tr('Login', 'تسجيل الدخول')),
          ),
        ],
      ),
    );
  }

  void _showRequireVerificationDialog({String? status, String? note}) {
    final tr = AppLocaleController.tr;
    final normalized = (status ?? '').trim().toUpperCase();
    final bool isPending = normalized == 'PENDING';
    final bool shouldPrefill =
        normalized == 'NEEDS_CLARIFICATION' || normalized == 'REJECTED';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              isPending
                  ? Icons.hourglass_top_rounded
                  : Icons.verified_user_outlined,
              color: isPending ? Colors.orange : Colors.teal,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isPending
                    ? tr('Verification Pending', 'الطلب قيد المراجعة')
                    : tr('Verify Your Identity', 'حالة توثيق الهوية'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildVerificationStatusBanner(normalized),
            const SizedBox(height: 12),
            Text(
              isPending
                  ? tr(
                      'Your identity verification is currently under review.',
                      'تم رفع بياناتك والطلب قيد المراجعة حالياً ولم يصدر رد بعد.',
                    )
                  : normalized == 'NOT_SUBMITTED'
                  ? tr(
                      'You have not submitted identity verification yet. Please verify your identity before listing a property.',
                      'لم تقم برفع بيانات توثيق الهوية بعد. يرجى تثبيت الهوية أولاً لتتمكن من رفع عقار.',
                    )
                  : tr(
                      'Please complete or update your identity verification to list a property.',
                      'يرجى إكمال أو تحديث تثبيت الهوية لتتمكن من رفع عقار على المنصة.',
                    ),
              style: TextStyle(color: Colors.grey.shade700, height: 1.4),
            ),
            if (note != null && note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Text(note, style: const TextStyle(fontSize: 13)),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('Cancel', 'إلغاء')),
          ),
          if (isPending)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PendingScreen(accessToken: _sessionToken),
                  ),
                );
              },
              child: Text(tr('View Status', 'عرض حالة الطلب')),
            ),
          if (!isPending)
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _openVerificationForm(note: note, shouldPrefill: shouldPrefill);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.verified_user_rounded, size: 18),
              label: Text(
                shouldPrefill
                    ? tr('Resubmit Identity', 'إعادة تثبيت الهوية')
                    : tr('Verify Identity', 'تثبيت الهوية'),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _onUserIconPressed() async {
    final tr = AppLocaleController.tr;

    if (!_isLoggedIn) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    if (_verificationStatus == null) {
      await _fetchVerificationStatus(showLoading: true);
    }

    if (!mounted) return;

    final role = _resolveUserRole();
    final bool isAdmin = role == 'ADMIN';
    final email = _sessionUser?['email']?.toString();
    final firstName = _sessionUser?['firstName']?.toString() ?? '';
    final lastName = _sessionUser?['lastName']?.toString() ?? '';
    final fullName = '$firstName $lastName'.trim();
    final status = (_verificationStatus ?? 'NOT_SUBMITTED').toUpperCase();
    final bool verified = _isIdentityVerified == true || status == 'APPROVED';
    final bool isPending = status == 'PENDING';
    final bool shouldPrefill =
        status == 'NEEDS_CLARIFICATION' || status == 'REJECTED';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: isAdmin ? Colors.indigo : Colors.teal,
              foregroundColor: Colors.white,
              child: Icon(
                isAdmin ? Icons.admin_panel_settings_rounded : Icons.person,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                tr('Account & Role', 'بيانات الحساب والصلاحية'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (fullName.isNotEmpty || (email != null && email.isNotEmpty)) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (fullName.isNotEmpty)
                      Text(
                        fullName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    if (email != null && email.isNotEmpty)
                      Text(
                        email,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.grey.shade700,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: isAdmin
                    ? Colors.indigo.withValues(alpha: 0.1)
                    : Colors.blueGrey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isAdmin
                      ? Colors.indigo.withValues(alpha: 0.4)
                      : Colors.blueGrey.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isAdmin
                        ? Icons.shield_rounded
                        : Icons.account_circle_outlined,
                    size: 19,
                    color: isAdmin ? Colors.indigo : Colors.blueGrey.shade700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('Role: $role', 'نوع الحساب (Role): $role'),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: isAdmin
                            ? Colors.indigo.shade800
                            : Colors.blueGrey.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isAdmin) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdminVerificationListScreen(
                          adminToken: _sessionToken,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(
                    Icons.admin_panel_settings_rounded,
                    size: 19,
                  ),
                  label: Text(
                    tr(
                      'Admin Verification Requests',
                      'صفحات الأدمن — طلبات التوثيق',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminPanelScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF112A46),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.fact_check_outlined, size: 19),
                  label: Text(
                    tr(
                      'Admin Listing Reviews',
                      'صفحات الأدمن — مراجعة الإعلانات',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            _buildVerificationStatusBanner(status),
            if (!verified) ...[
              const SizedBox(height: 12),
              if (isPending)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PendingScreen(accessToken: _sessionToken),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange.shade800,
                      side: BorderSide(color: Colors.orange.shade700),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.hourglass_top_rounded, size: 18),
                    label: Text(
                      tr('View Pending Status', 'متابعة حالة المراجعة'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openVerificationForm(
                        note: _verificationNote,
                        shouldPrefill: shouldPrefill,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.teal,
                      side: const BorderSide(color: Colors.teal),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.verified_user_outlined, size: 18),
                    label: Text(
                      shouldPrefill
                          ? tr('Resubmit Identity', 'إعادة إثبات الهوية')
                          : tr('Verify Identity', 'إثبات الهوية'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await AuthStorage.instance.clear();
              setState(() {
                _sessionToken = null;
                _sessionUser = null;
                _isIdentityVerified = null;
                _verificationStatus = null;
                _verificationNote = null;
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    tr('Logged out', 'تم تسجيل الخروج من الجلسة الحالية'),
                  ),
                ),
              );
            },
            child: Text(
              tr('Logout', 'تسجيل الخروج'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
            ),
            child: Text(tr('OK', 'حسناً')),
          ),
        ],
      ),
    );
  }

  Future<void> _onAddPropertyPressed() async {
    final tr = AppLocaleController.tr;

    if (!_isLoggedIn) {
      _showRequireLoginDialog(tr('listing a property', 'رفع عقار'));
      return;
    }

    if (_isCheckingHostStatus) return;

    final data = await _fetchVerificationStatus(showLoading: true);
    if (!mounted || data == null) return;

    final bool canHost = data['canHost'] == true;
    final String status = (data['verificationStatus'] ?? '').toString();
    final String? clarificationMessage = data['clarificationMessage']
        ?.toString();
    final String? rejectionReason = data['rejectionReason']?.toString();
    final note =
        (clarificationMessage != null && clarificationMessage.trim().isNotEmpty)
        ? clarificationMessage.trim()
        : (rejectionReason != null && rejectionReason.trim().isNotEmpty)
        ? rejectionReason.trim()
        : null;

    if (canHost || status.toUpperCase() == 'APPROVED') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const HostDashboardScreen()),
      );
      return;
    }

    _showRequireVerificationDialog(status: status, note: note);
  }

  Widget _buildPropertyGridCard(Map<String, dynamic> prop) {
    final tr = AppLocaleController.tr;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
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
            Stack(
              children: [
                Container(
                  height: 132,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.teal.withValues(alpha: 0.08),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(18),
                    ),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.apartment_rounded,
                          size: 38,
                          color: Colors.teal.withValues(alpha: 0.7),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr('[Property Image]', '[صورة العقار]'),
                          style: TextStyle(
                            color: Colors.teal.shade800,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      prop['type']!,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.68),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Colors.amber,
                          size: 14,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          prop['rating']!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      prop['title']!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.place_outlined,
                          size: 15,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            prop['location']!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Divider(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr(
                            '${prop['price']} EGP / night',
                            '${prop['price']} ج.م / ليلة',
                          ),
                          style: const TextStyle(
                            color: Colors.teal,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                          color: Colors.grey.shade500,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPropertiesTableCard(List<Map<String, dynamic>> properties) {
    final tr = AppLocaleController.tr;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            Colors.teal.withValues(alpha: 0.08),
          ),
          columnSpacing: 22,
          horizontalMargin: 18,
          columns: [
            DataColumn(
              label: Text(
                tr('Property', 'العقار'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                tr('Type', 'النوع'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                tr('Location', 'الموقع'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                tr('Rating', 'التقييم'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                tr('Price / Night', 'السعر / ليلة'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
          rows: properties.map((prop) {
            return DataRow(
              onSelectChanged: (_) {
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
              cells: [
                DataCell(
                  SizedBox(
                    width: 220,
                    child: Text(
                      prop['title']!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.teal.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      prop['type']!,
                      style: const TextStyle(
                        color: Colors.teal,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                DataCell(Text(prop['location']!)),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: Colors.amber,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        prop['rating']!,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                DataCell(
                  Text(
                    tr('${prop['price']} EGP', '${prop['price']} ج.م'),
                    style: const TextStyle(
                      color: Colors.teal,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final bool isTablet = screenWidth >= 650;
    final bool isDesktop = screenWidth >= 1024;
    final double horizontalMargin = isDesktop ? 32 : (isTablet ? 24 : 16);

    final List<Map<String, dynamic>> categories = [
      {'title': tr('Beaches', 'شواطئ'), 'icon': Icons.beach_access_rounded},
      {
        'title': tr('Weekend Getaways', 'عطلات نهاية الأسبوع'),
        'icon': Icons.weekend_rounded,
      },
      {
        'title': tr('City Stays', 'إقامات المدن'),
        'icon': Icons.location_city_rounded,
      },
      {'title': tr('Luxury', 'الفخامة'), 'icon': Icons.diamond_outlined},
    ];

    final List<Map<String, dynamic>> featuredProperties = [
      {
        'title': tr(
          'Beachfront Chalet - North Coast',
          'شاليه بإطلالة مباشرة على البحر - الساحل الشمالي',
        ),
        'location': tr('North Coast, Egypt', 'الساحل الشمالي، مصر'),
        'price': '2,500',
        'type': tr('Chalet', 'شاليه'),
        'rating': '4.9',
      },
      {
        'title': tr('Modern Apartment in Zamalek', 'شقة مودرن في قلب الزمالك'),
        'location': tr('Cairo, Egypt', 'القاهرة، مصر'),
        'price': '1,400',
        'type': tr('Apartment', 'شقة'),
        'rating': '4.7',
      },
      {
        'title': tr(
          'Private Villa with Pool - El Gouna',
          'فيلا خاصة بمسبح وحديقة - الجونة',
        ),
        'location': tr('Hurghada, Egypt', 'الغردقة، مصر'),
        'price': '4,800',
        'type': tr('Villa', 'فيلا'),
        'rating': '5.0',
      },
    ];

    final selectedDates = _altDates
        ? tr('Nov 25 - Nov 28', '25 نوفمبر - 28 نوفمبر')
        : tr('Nov 20 - Nov 23', '20 نوفمبر - 23 نوفمبر');

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6F6),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.real_estate_agent_rounded,
                color: Colors.teal,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'StayHub',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Colors.teal,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
        actions: [
          const LanguageToggleButton(),
          const SizedBox(width: 4),
          Tooltip(
            message: tr('List a Property', 'رفع عقار'),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                onPressed: _isCheckingHostStatus ? null : _onAddPropertyPressed,
                icon: _isCheckingHostStatus
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.add_home_work_outlined,
                        color: Colors.teal,
                      ),
              ),
            ),
          ),
          Tooltip(
            message: _isLoggedIn
                ? tr('Account Status', 'حالة الحساب')
                : tr('Login', 'تسجيل الدخول'),
            child: Container(
              margin: const EdgeInsets.only(
                top: 8,
                bottom: 8,
                left: 8,
                right: 4,
              ),
              decoration: BoxDecoration(
                color: _isLoggedIn
                    ? Colors.teal
                    : Colors.grey.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                onPressed: _onUserIconPressed,
                icon: Icon(
                  _isLoggedIn ? Icons.person : Icons.person_outline,
                  color: _isLoggedIn ? Colors.white : Colors.grey.shade800,
                ),
              ),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.teal, Color(0xFF00695C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text(
                    'StayHub',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr(
                      'Quick Navigation Across All Screens',
                      'التنقل السريع بين شاشات التطبيق',
                    ),
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home_rounded),
              title: Text(tr('1. Home Page', '1. الصفحة الرئيسية (Home)')),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.search_rounded),
              title: Text(
                tr('2. Search Results & Filters', '2. نتائج البحث والفلترة'),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SearchResultsScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.verified_user_rounded),
              title: Text(
                tr('3. Host KYC Verification', '3. توثيق هوية المضيف (KYC)'),
              ),
              onTap: () {
                Navigator.pop(context);
                _openVerificationForm();
              },
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_rounded),
              title: Text(tr('4. Host Dashboard', '4. لوحة تحكم المضيف')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const HostDashboardScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.admin_panel_settings_rounded),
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
              leading: const Icon(Icons.language_rounded, color: Colors.teal),
              title: Text(
                tr(
                  'Switch to Arabic (العربية)',
                  'التبديل إلى الإنجليزية (English)',
                ),
              ),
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
        padding: EdgeInsets.symmetric(
          horizontal: horizontalMargin,
          vertical: 20,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // قسم البحث الرئيسي مع مسافات جانبية داخلية ومحدودية عرض
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(isTablet ? 24 : 18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00796B), Color(0xFF004D40)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.teal.withValues(alpha: 0.2),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(
                          'Find your next stay',
                          'اعثر على إقامتك المثالية بسهولة',
                        ),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isTablet ? 25 : 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          'Curated apartments, villas, and coastal getaways.',
                          'شقق وفيلات وشاليهات مختارة بعناية لرحلاتك.',
                        ),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            TextField(
                              controller: _locationController,
                              decoration: InputDecoration(
                                labelText: tr(
                                  'Location / Destination',
                                  'المنطقة / الوجهة',
                                ),
                                hintText: tr(
                                  'e.g. North Coast, Cairo...',
                                  'مثال: الساحل الشمالي، القاهرة...',
                                ),
                                prefixIcon: const Icon(
                                  Icons.location_on_outlined,
                                  color: Colors.teal,
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF6F8F8),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        _altDates = !_altDates;
                                      });
                                    },
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 11,
                                        horizontal: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      side: BorderSide(
                                        color: Colors.grey.shade300,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.calendar_today_rounded,
                                      size: 16,
                                      color: Colors.teal,
                                    ),
                                    label: Text(
                                      selectedDates,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade800,
                                      ),
                                    ),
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
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 11,
                                        horizontal: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      side: BorderSide(
                                        color: Colors.grey.shade300,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.people_outline_rounded,
                                      size: 16,
                                      color: Colors.teal,
                                    ),
                                    label: Text(
                                      tr(
                                        '$_guestsCount Guests',
                                        '$_guestsCount ضيوف',
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => SearchResultsScreen(
                                        initialQuery:
                                            _locationController.text
                                                .trim()
                                                .isEmpty
                                            ? null
                                            : _locationController.text.trim(),
                                      ),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.teal,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.search_rounded),
                                label: Text(
                                  tr('Search Properties', 'بحث عن عقار'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 26),

                // الفئات بشكل شبكي جدولي متناسق
                Text(
                  tr('Browse by Category', 'تصفح حسب الفئة'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: categories.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isDesktop ? 4 : 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: isDesktop ? 2.4 : 2.1,
                  ),
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SearchResultsScreen(
                              initialQuery: cat['title']?.toString(),
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: Colors.teal.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                cat['icon'],
                                color: Colors.teal,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                cat['title'],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 28),

                // رأس العقارات المميزة مع زر تبديل بين الشبكة والجدول
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        tr(
                          'Featured & Recommended',
                          'العقارات المميزة والمقترحة',
                        ),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: tr('Grid View', 'عرض شبكي'),
                          onPressed: () {
                            setState(() => _compactTableView = false);
                          },
                          icon: Icon(
                            Icons.grid_view_rounded,
                            color: !_compactTableView
                                ? Colors.teal
                                : Colors.grey.shade500,
                          ),
                        ),
                        IconButton(
                          tooltip: tr('Table View', 'عرض جدول'),
                          onPressed: () {
                            setState(() => _compactTableView = true);
                          },
                          icon: Icon(
                            Icons.table_rows_rounded,
                            color: _compactTableView
                                ? Colors.teal
                                : Colors.grey.shade500,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SearchResultsScreen(),
                              ),
                            );
                          },
                          child: Text(
                            tr('View All', 'عرض الكل'),
                            style: const TextStyle(
                              color: Colors.teal,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                if (_compactTableView)
                  _buildPropertiesTableCard(featuredProperties)
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: featuredProperties.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isDesktop ? 3 : (isTablet ? 2 : 1),
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: isDesktop
                          ? 0.95
                          : (isTablet ? 0.92 : 1.12),
                    ),
                    itemBuilder: (context, index) {
                      return _buildPropertyGridCard(featuredProperties[index]);
                    },
                  ),

                const SizedBox(height: 70),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
