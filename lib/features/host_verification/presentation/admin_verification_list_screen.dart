import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:stayhub/features/auth/data/auth_service.dart';
import 'package:stayhub/features/host_verification/presentation/admin_verification_detail_screen.dart';

class AdminVerificationListScreen extends StatefulWidget {
  final String? adminToken;

  const AdminVerificationListScreen({super.key, this.adminToken});

  @override
  State<AdminVerificationListScreen> createState() =>
      _AdminVerificationListScreenState();
}

class _AdminVerificationListScreenState
    extends State<AdminVerificationListScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedStatus = 'PENDING';
  List<Map<String, dynamic>> _requests = [];
  int _totalElements = 0;

  static const List<String> _statuses = [
    'PENDING',
    'NEEDS_CLARIFICATION',
    'APPROVED',
    'REJECTED',
    'ALL',
  ];

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  Future<void> _fetchRequests() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final headers = <String, dynamic>{'Accept': 'application/json'};
      if (widget.adminToken != null && widget.adminToken!.trim().isNotEmpty) {
        headers['Authorization'] = 'Bearer ${widget.adminToken!.trim()}';
      }

      final dio = Dio(
        BaseOptions(
          baseUrl: AuthService.defaultBaseUrl,
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 15),
          headers: headers,
        ),
      );

      final queryParams = <String, dynamic>{
        'page': 0,
        'size': 20,
        'sort': 'submittedAt,desc',
      };
      if (_selectedStatus != 'ALL') {
        queryParams['status'] = _selectedStatus;
      }

      final response = await dio.get(
        '/admin/host-verifications',
        queryParameters: queryParams,
      );

      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      final rawContent = data['content'] is List ? data['content'] as List : [];

      if (!mounted) return;
      setState(() {
        _requests = rawContent
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _totalElements =
            (data['totalElements'] as num?)?.toInt() ?? _requests.length;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = AuthService.parseErrorMessage(
          e,
          fallback: 'تعذر تحميل قائمة طلبات التوثيق.',
        );
      });
    }
  }

  Color _badgeColor(String status) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F8),
      appBar: AppBar(
        title: Text(
          'طلبات توثيق المضيفين ($_totalElements)',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _fetchRequests,
            icon: const Icon(Icons.refresh_rounded, color: Colors.teal),
          ),
        ],
      ),
      body: Column(
        children: [
          // شريط الفلاتر
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            color: Colors.white,
            child: SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _statuses.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final st = _statuses[index];
                  final isSelected = _selectedStatus == st;
                  return FilterChip(
                    label: Text(
                      st == 'ALL' ? 'الكل' : _localizedStatus(st),
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey.shade800,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: Colors.teal,
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? Colors.teal : Colors.grey.shade300,
                      ),
                    ),
                    onSelected: (_) {
                      if (_selectedStatus != st) {
                        setState(() => _selectedStatus = st);
                        _fetchRequests();
                      }
                    },
                  );
                },
              ),
            ),
          ),
          const Divider(height: 1),

          // محتوى القائمة
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.teal),
                  )
                : _errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 48,
                            color: Colors.red.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 15),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _fetchRequests,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('إعادة المحاولة'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _requests.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'لا توجد طلبات في هذه الحالة حالياً.',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _fetchRequests,
                    color: Colors.teal,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _requests.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = _requests[index];
                        final id = (item['id'] ?? '').toString();
                        final fullName = (item['fullName'] ?? 'بدون اسم')
                            .toString();
                        final status = (item['status'] ?? 'PENDING').toString();
                        final submittedAt = (item['submittedAt'] ?? '')
                            .toString();
                        final color = _badgeColor(status);

                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () async {
                                final updated = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        AdminVerificationDetailScreen(
                                          verificationId: id,
                                          adminToken: widget.adminToken,
                                        ),
                                  ),
                                );
                                if (updated == true) {
                                  _fetchRequests();
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.verified_user_outlined,
                                        color: color,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            fullName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            submittedAt.isNotEmpty
                                                ? 'تم الإرسال: $submittedAt'
                                                : 'ID: $id',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        _localizedStatus(status),
                                        style: TextStyle(
                                          color: color,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
