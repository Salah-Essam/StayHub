import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:stayhub/features/auth/data/auth_service.dart';

class AdminVerificationDetailScreen extends StatefulWidget {
  final String verificationId;
  final String? adminToken;

  const AdminVerificationDetailScreen({
    super.key,
    required this.verificationId,
    this.adminToken,
  });

  @override
  State<AdminVerificationDetailScreen> createState() =>
      _AdminVerificationDetailScreenState();
}

class _AdminVerificationDetailScreenState
    extends State<AdminVerificationDetailScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _data;

  Dio _buildDio() {
    final headers = <String, dynamic>{'Accept': 'application/json'};
    if (widget.adminToken != null && widget.adminToken!.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer ${widget.adminToken!.trim()}';
    }
    return Dio(
      BaseOptions(
        baseUrl: AuthService.defaultBaseUrl,
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 15),
        headers: headers,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _fetchVerificationDetails();
  }

  Future<void> _fetchVerificationDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _buildDio().get(
        '/admin/host-verifications/${widget.verificationId}',
      );

      if (!mounted) return;
      setState(() {
        _data = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : <String, dynamic>{};
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _parseAdminError(
          e,
          fallback: 'تعذر تحميل تفاصيل طلب التوثيق.',
        );
      });
    }
  }

  String _parseAdminError(Object e, {required String fallback}) {
    if (e is DioException && e.response != null) {
      final code = e.response!.statusCode;
      if (code == 401) return 'غير مصرح: يرجى تسجيل الدخول بحساب مشرف (401).';
      if (code == 403) return 'ليس لديك صلاحية مشرف للوصول لهذه الصفحة (403).';
      if (code == 404) return 'طلب التوثيق غير موجود (404).';
      if (code == 409) {
        return AuthService.parseErrorMessage(
          e,
          fallback: 'تم البت في هذا الطلب مسبقاً أو حدث تعارض في الحالة (409).',
        );
      }
    }
    return AuthService.parseErrorMessage(e, fallback: fallback);
  }

  Future<void> _makeDecision(
    String decision, {
    String? reason,
    bool retryAllowed = true,
    List<String>? requiredCorrections,
  }) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          const Center(child: CircularProgressIndicator(color: Colors.teal)),
    );

    final Map<String, dynamic> body = {'decision': decision};
    if (decision == 'REJECTED') {
      body['reason'] = reason ?? '';
      body['retryAllowed'] = retryAllowed;
    } else if (decision == 'NEEDS_CLARIFICATION') {
      body['reason'] = reason ?? '';
      body['requiredCorrections'] = requiredCorrections ?? ['ID_FRONT'];
    }

    try {
      await _buildDio().patch(
        '/admin/host-verifications/${widget.verificationId}/decision',
        data: body,
      );

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم تحديث حالة الطلب بنجاح إلى: ${_localizedStatus(decision)}',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      final msg = _parseAdminError(e, fallback: 'تعذر إرسال قرار المشرف.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
      );
    }
  }

  void _showDecisionDialog(String decisionType) {
    final reasonController = TextEditingController();
    bool retryAllowed = true;
    final Set<String> selectedCorrections = {'ID_FRONT'};

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            decisionType == 'REJECTED'
                ? 'رفض طلب التوثيق'
                : 'طلب توضيح أو تعديل مستندات',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: decisionType == 'REJECTED'
                        ? 'اكتب سبب الرفض...'
                        : 'اكتب الرسالة التي ستظهر للمستخدم...',
                    filled: true,
                    fillColor: const Color(0xFFF6F8F8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                if (decisionType == 'REJECTED') ...[
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('السماح بإعادة التقديم'),
                    value: retryAllowed,
                    activeThumbColor: Colors.teal,
                    onChanged: (val) =>
                        setDialogState(() => retryAllowed = val),
                  ),
                ],
                if (decisionType == 'NEEDS_CLARIFICATION') ...[
                  const SizedBox(height: 14),
                  const Text(
                    'المستندات المطلوب تعديلها:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final item in const {
                        'ID_FRONT': 'وجه البطاقة',
                        'ID_BACK': 'ظهر البطاقة',
                        'SELFIE_PHOTO': 'السيلفي',
                      }.entries)
                        FilterChip(
                          label: Text(item.value),
                          selected: selectedCorrections.contains(item.key),
                          selectedColor: Colors.teal.withValues(alpha: 0.2),
                          onSelected: (selected) {
                            setDialogState(() {
                              if (selected) {
                                selectedCorrections.add(item.key);
                              } else if (selectedCorrections.length > 1) {
                                selectedCorrections.remove(item.key);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                if (reasonController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('يرجى كتابة السبب أولاً')),
                  );
                  return;
                }
                Navigator.pop(context);
                _makeDecision(
                  decisionType,
                  reason: reasonController.text.trim(),
                  retryAllowed: retryAllowed,
                  requiredCorrections: selectedCorrections.toList(),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: decisionType == 'REJECTED'
                    ? Colors.red
                    : Colors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('إرسال القرار'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFaceMatchCard(Map<String, dynamic>? faceMatch) {
    if (faceMatch == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Icon(
              Icons.face_retouching_off_outlined,
              color: Colors.grey.shade600,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'نتيجة مطابقة الوجه (AI): لا توجد نتيجة محفوظة لهذا الطلب بعد.',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final rawResult = (faceMatch['result'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
    final isMatch = rawResult == 'MATCH';
    final double rawSim = ((faceMatch['similarity'] ?? 0) as num).toDouble();
    final double normalizedRatio = rawSim > 1.0 ? (rawSim / 100.0) : rawSim;
    final double clampedRatio = normalizedRatio.clamp(0.0, 1.0);
    final String percentageText = (clampedRatio * 100).toStringAsFixed(1);
    final Color accentColor = isMatch
        ? Colors.green.shade700
        : Colors.red.shade700;
    final Color bgColor = isMatch ? Colors.green.shade50 : Colors.red.shade50;
    final Color borderColor = isMatch
        ? Colors.green.shade300
        : Colors.red.shade300;
    final String statusText = isMatch
        ? 'متطابق مع صورة البطاقة (MATCH)'
        : rawResult.isEmpty
        ? 'غير محدد'
        : 'غير متطابق ($rawResult)';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isMatch
                      ? Icons.verified_user_rounded
                      : Icons.face_retouching_natural,
                  color: accentColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'نتيجة مطابقة الوجه بالذكاء الاصطناعي (Face Match)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      statusText,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  '$percentageText%',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: clampedRatio,
              minHeight: 8,
              backgroundColor: Colors.white,
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final documents = _data?['documents'] is Map<String, dynamic>
        ? _data!['documents'] as Map<String, dynamic>
        : <String, dynamic>{};
    final faceMatch = _data?['latestFaceMatch'] is Map<String, dynamic>
        ? _data!['latestFaceMatch'] as Map<String, dynamic>
        : null;
    final status = (_data?['status'] ?? '').toString().toUpperCase();
    final isFinalState = status == 'APPROVED' || status == 'REJECTED';

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F8),
      appBar: AppBar(
        title: const Text(
          'تفاصيل طلب التوثيق',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _fetchVerificationDetails,
            icon: const Icon(Icons.refresh_rounded, color: Colors.teal),
            tooltip: 'تحديث',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 52,
                      color: Colors.red.shade600,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _fetchVerificationDetails,
                      icon: const Icon(Icons.refresh),
                      label: const Text('إعادة المحاولة'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // بطاقة معلومات المستخدم
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.teal.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Colors.teal,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (_data?['fullName'] ?? '').toString(),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.phone,
                                        size: 14,
                                        color: Colors.grey.shade600,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        (_data?['phoneNumber'] ?? '')
                                            .toString(),
                                        style: TextStyle(
                                          color: Colors.grey.shade700,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 30),
                        Row(
                          children: [
                            _buildInfoChip(
                              icon: Icons.badge_outlined,
                              label: 'الحالة',
                              value: _localizedStatus(status),
                              color: _getStatusColor(status),
                            ),
                            const SizedBox(width: 12),
                            _buildInfoChip(
                              icon: Icons.schedule,
                              label: 'تاريخ الإرسال',
                              value: (_data?['submittedAt'] ?? '').toString(),
                              color: Colors.teal,
                            ),
                          ],
                        ),
                        if (_data?['clarificationMessage'] != null &&
                            _data!['clarificationMessage']
                                .toString()
                                .trim()
                                .isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.amber.shade300),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: Colors.amber.shade800,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'ملاحظة: ${_data!['clarificationMessage']}',
                                    style: TextStyle(
                                      color: Colors.amber.shade900,
                                      fontSize: 13,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // نتيجة مطابقة الوجه للمشرف
                  _buildFaceMatchCard(faceMatch),
                  const SizedBox(height: 20),

                  // المستندات
                  const Text(
                    'المستندات المرفقة للمراجعة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  _AdminDocumentImageCard(
                    title: 'وجه البطاقة (ID Front)',
                    imageUrl: documents['idFrontUrl']?.toString(),
                    adminToken: widget.adminToken,
                    aspectRatio: 1.58,
                  ),
                  const SizedBox(height: 16),
                  _AdminDocumentImageCard(
                    title: 'ظهر البطاقة (ID Back)',
                    imageUrl: documents['idBackUrl']?.toString(),
                    adminToken: widget.adminToken,
                    aspectRatio: 1.58,
                  ),
                  const SizedBox(height: 16),

                  Center(
                    child: SizedBox(
                      width: 220,
                      child: _AdminDocumentImageCard(
                        title: 'الصورة الشخصية (Selfie)',
                        imageUrl: documents['selfiePhotoUrl']?.toString(),
                        adminToken: widget.adminToken,
                        aspectRatio: 1.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // أزرار القرارات
                  if (!isFinalState)
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _makeDecision('APPROVED'),
                            icon: const Icon(
                              Icons.check_circle_outline,
                              size: 18,
                            ),
                            label: const Text('موافقة'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () =>
                                _showDecisionDialog('NEEDS_CLARIFICATION'),
                            icon: const Icon(Icons.info_outline, size: 18),
                            label: const Text('توضيح'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _showDecisionDialog('REJECTED'),
                            icon: const Icon(Icons.cancel_outlined, size: 18),
                            label: const Text('رفض'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'تم حسم هذا الطلب مسبقاً بحالة: ${_localizedStatus(status)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  String _localizedStatus(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':
        return 'مقبول';
      case 'REJECTED':
        return 'مرفوض';
      case 'NEEDS_CLARIFICATION':
        return 'مطلوب توضيح';
      case 'PENDING':
        return 'قيد المراجعة';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'APPROVED':
        return Colors.green;
      case 'REJECTED':
        return Colors.red;
      case 'NEEDS_CLARIFICATION':
        return Colors.orange;
      case 'PENDING':
      default:
        return Colors.teal;
    }
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                  ),
                  Text(
                    value,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: color,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

class _AdminDocumentImageCard extends StatefulWidget {
  final String title;
  final String? imageUrl;
  final String? adminToken;
  final double aspectRatio;

  const _AdminDocumentImageCard({
    required this.title,
    required this.imageUrl,
    this.adminToken,
    this.aspectRatio = 1.58,
  });

  @override
  State<_AdminDocumentImageCard> createState() =>
      _AdminDocumentImageCardState();
}

class _AdminDocumentImageCardState extends State<_AdminDocumentImageCard> {
  Uint8List? _bytes;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _loadProtectedImage();
  }

  @override
  void didUpdateWidget(covariant _AdminDocumentImageCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.adminToken != widget.adminToken) {
      _loadProtectedImage();
    }
  }

  Future<void> _loadProtectedImage() async {
    final rawUrl = widget.imageUrl?.trim();
    if (rawUrl == null || rawUrl.isEmpty) {
      setState(() => _failed = true);
      return;
    }

    setState(() {
      _loading = true;
      _failed = false;
      _bytes = null;
    });

    try {
      final isAbsolute =
          rawUrl.startsWith('http://') || rawUrl.startsWith('https://');
      final headers = <String, dynamic>{};
      if (!isAbsolute &&
          widget.adminToken != null &&
          widget.adminToken!.trim().isNotEmpty) {
        headers['Authorization'] = 'Bearer ${widget.adminToken!.trim()}';
      }

      final dio = Dio(
        BaseOptions(
          baseUrl: AuthService.defaultBaseUrl,
          responseType: ResponseType.bytes,
          headers: headers,
        ),
      );

      final response = await dio.get<List<int>>(rawUrl);
      if (!mounted) return;
      if (response.data != null && response.data!.isNotEmpty) {
        setState(() {
          _bytes = Uint8List.fromList(response.data!);
          _loading = false;
        });
      } else {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: widget.aspectRatio,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF6F8F8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            clipBehavior: Clip.antiAlias,
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.teal),
                  )
                : _bytes != null
                ? Image.memory(
                    _bytes!,
                    fit: BoxFit.contain,
                    width: double.infinity,
                  )
                : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.broken_image_outlined,
                          color: Colors.grey.shade400,
                          size: 32,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _failed ? 'تعذر تحميل الصورة' : 'لا يوجد رابط صورة',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
