import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/features/auth/data/auth_service.dart';
import 'package:stayhub/features/listings/data/listings_api_service.dart';
import 'package:stayhub/features/listings/models/listing_models.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  static const Color _bgCream = Color(0xFFF8F7F3);
  static const Color _bgWarm = Color(0xFFEFECE5);
  static const Color _navy = Color(0xFF112A46);
  static const Color _navyDeep = Color(0xFF0D2238);
  static const Color _terracotta = Color(0xFFC9694B);
  static const Color _borderSoft = Color(0xFFE9E6DE);
  static const Color _mutedSlate = Color(0xFF6E7A86);

  final ListingsApiService _api = ListingsApiService();

  String _selectedStatus = 'PENDING_REVIEW';
  List<ListingDetailsModel> _listings = <ListingDetailsModel>[];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadAdminListings();
  }

  Future<void> _loadAdminListings() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items = await _api.getAdminListings(status: _selectedStatus);
      if (!mounted) return;
      setState(() {
        _listings = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final tr = AppLocaleController.tr;
      String msg = AuthService.parseErrorMessage(
        e,
        fallback: tr(
          'Failed to load listings for review.',
          'تعذر تحميل قائمة العقارات للمراجعة.',
        ),
      );
      if (e is DioException) {
        final code = e.response?.statusCode;
        if (code == 401) {
          msg = tr(
            'Please sign in as an admin.',
            'يرجى تسجيل الدخول بحساب مشرف.',
          );
        } else if (code == 403) {
          msg = tr(
            'Access denied: ADMIN role is required.',
            'غير مصرح: هذه الصفحة تتطلب صلاحية ADMIN.',
          );
        }
      }
      setState(() {
        _errorMessage = msg;
        _isLoading = false;
      });
    }
  }

  Future<void> _openListingReviewDialog(int listingId) async {
    final tr = AppLocaleController.tr;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          const Center(child: CircularProgressIndicator(color: _terracotta)),
    );

    ListingDetailsModel? details;
    try {
      details = await _api.getAdminListingDetails(listingId);
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showSnack(
        AuthService.parseErrorMessage(
          e,
          fallback: tr(
            'Could not load listing details.',
            'تعذر تحميل تفاصيل العقار.',
          ),
        ),
        isError: true,
      );
      return;
    }

    if (!mounted) return;
    Navigator.pop(context); // Close loading dialog

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _AdminListingReviewSheet(
        details: details!,
        api: _api,
        onDecisionSubmitted: () {
          Navigator.pop(ctx);
          _loadAdminListings();
        },
        onError: (msg) => _showSnack(msg, isError: true),
        onSuccess: (msg) => _showSnack(msg),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? const Color(0xFFB93838) : _navy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;

    final List<({String code, String label})> statusTabs =
        <({String code, String label})>[
          (code: 'PENDING_REVIEW', label: tr('Pending Review', 'قيد المراجعة')),
          (code: 'NEEDS_CHANGES', label: tr('Needs Changes', 'مطلوب تعديلات')),
          (code: 'PUBLISHED', label: tr('Published', 'منشور')),
          (code: 'REJECTED', label: tr('Rejected', 'مرفوض')),
          (code: 'SUSPENDED', label: tr('Suspended', 'موقوف')),
          (code: 'DRAFT', label: tr('Draft', 'مسودة')),
        ];

    return Scaffold(
      backgroundColor: _bgCream,
      appBar: AppBar(
        backgroundColor: _navyDeep,
        foregroundColor: Colors.white,
        title: Text(
          tr('Admin Listing Review', 'مراجعة العقارات (الإدارة)'),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: tr('Refresh', 'تحديث'),
            onPressed: _isLoading ? null : _loadAdminListings,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const LanguageToggleButton(),
        ],
      ),
      body: Column(
        children: [
          // Status filter bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: statusTabs.map((tab) {
                  final active = _selectedStatus == tab.code;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        if (_selectedStatus != tab.code) {
                          setState(() => _selectedStatus = tab.code);
                          _loadAdminListings();
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: active ? _navy : _bgCream,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: active ? _navy : const Color(0xFFD8D3C9),
                          ),
                        ),
                        child: Text(
                          tab.label,
                          style: TextStyle(
                            color: active ? Colors.white : _navy,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(height: 1, color: _borderSoft),

          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _terracotta),
                  )
                : _errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.gpp_bad_outlined,
                            color: Color(0xFFB93838),
                            size: 40,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _navy,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton(
                            onPressed: _loadAdminListings,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _navy,
                              foregroundColor: Colors.white,
                            ),
                            child: Text(tr('Retry', 'إعادة المحاولة')),
                          ),
                        ],
                      ),
                    ),
                  )
                : _listings.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        tr(
                          'No listings found with status $_selectedStatus.',
                          'لا توجد عقارات بحالة $_selectedStatus حالياً.',
                        ),
                        style: const TextStyle(
                          color: _mutedSlate,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    color: _terracotta,
                    onRefresh: _loadAdminListings,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _listings.length,
                      itemBuilder: (context, index) {
                        final item = _listings[index];
                        final int id = item.id;
                        final String title =
                            (item.title != null &&
                                item.title!.trim().isNotEmpty)
                            ? item.title!
                            : 'Listing #$id';
                        final String categoryName = item.category?.name ?? '';
                        final String? coverUrl = item.photos.isNotEmpty
                            ? item.photos.first.url
                            : null;
                        final String submittedAt = (item.submittedAt ?? '')
                            .toString()
                            .split('T')
                            .first;
                        final int? hostId = item.hostId;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: _borderSoft),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _openListingReviewDialog(id),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius:
                                      const BorderRadiusDirectional.only(
                                        topStart: Radius.circular(18),
                                        bottomStart: Radius.circular(18),
                                      ),
                                  child: Container(
                                    width: 98,
                                    height: 96,
                                    color: _bgWarm,
                                    child:
                                        coverUrl != null && coverUrl.isNotEmpty
                                        ? Image.network(
                                            coverUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                const Icon(
                                                  Icons.apartment_rounded,
                                                  color: _navy,
                                                  size: 30,
                                                ),
                                          )
                                        : const Icon(
                                            Icons.apartment_rounded,
                                            color: _navy,
                                            size: 30,
                                          ),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            if (categoryName.isNotEmpty)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: _bgWarm,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  categoryName,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: _navy,
                                                  ),
                                                ),
                                              ),
                                            const Spacer(),
                                            Text(
                                              '#$id${hostId != null ? ' • Host #$hostId' : ''}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: _mutedSlate,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: _navy,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Text(
                                              submittedAt.isNotEmpty
                                                  ? '${tr('Submitted:', 'تاريخ الإرسال:')} $submittedAt'
                                                  : _selectedStatus,
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: _mutedSlate,
                                              ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              tr('Review →', 'مراجعة ←'),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: _terracotta,
                                              ),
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
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _AdminListingReviewSheet extends StatefulWidget {
  final ListingDetailsModel details;
  final ListingsApiService api;
  final VoidCallback onDecisionSubmitted;
  final void Function(String message) onError;
  final void Function(String message) onSuccess;

  const _AdminListingReviewSheet({
    required this.details,
    required this.api,
    required this.onDecisionSubmitted,
    required this.onError,
    required this.onSuccess,
  });

  @override
  State<_AdminListingReviewSheet> createState() =>
      _AdminListingReviewSheetState();
}

class _AdminListingReviewSheetState extends State<_AdminListingReviewSheet> {
  static const Color _bgCream = Color(0xFFF8F7F3);
  static const Color _navy = Color(0xFF112A46);
  static const Color _terracotta = Color(0xFFC9694B);
  static const Color _borderSoft = Color(0xFFE9E6DE);
  static const Color _mutedSlate = Color(0xFF6E7A86);

  String _decision = 'APPROVED';
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitDecision() async {
    final tr = AppLocaleController.tr;
    final reason = _reasonController.text.trim();
    final notes = _notesController.text.trim();

    if ((_decision == 'REJECTED' || _decision == 'NEEDS_CHANGES') &&
        reason.isEmpty) {
      widget.onError(
        tr(
          'Reason is required for REJECTED or NEEDS_CHANGES.',
          'حقل السبب (reason) مطلوب عند الرفض أو طلب التعديلات.',
        ),
      );
      return;
    }

    if (_decision == 'NEEDS_CHANGES' && notes.isEmpty) {
      widget.onError(
        tr(
          'Admin notes are required when requesting changes.',
          'ملاحظات الإدارة (adminNotes) إلزامية عند طلب تعديلات.',
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await widget.api.submitAdminDecision(
        widget.details.id,
        decision: _decision,
        reason: reason.isEmpty ? null : reason,
        adminNotes: notes.isEmpty ? null : notes,
      );

      if (!mounted) return;
      widget.onSuccess(
        tr(
          'Decision ($_decision) recorded successfully.',
          'تم تسجيل القرار ($_decision) بنجاح.',
        ),
      );
      widget.onDecisionSubmitted();
    } catch (e) {
      if (!mounted) return;
      String msg = AuthService.parseErrorMessage(
        e,
        fallback: tr('Failed to submit decision.', 'تعذر حفظ قرار المراجعة.'),
      );
      if (e is DioException && e.response?.statusCode == 409) {
        msg = tr(
          'Conflict: This listing is no longer in PENDING_REVIEW status.',
          'تعارض: هذا العقار لم يعد في حالة PENDING_REVIEW.',
        );
      }
      widget.onError(msg);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;
    final d = widget.details;
    final bool canDecide = d.status == 'PENDING_REVIEW';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD8D3C9),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '${d.title ?? 'Listing #${d.id}'} (#${d.id})',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _navy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${tr('Status:', 'الحالة:')} ${d.status} • ${d.category?.name ?? ''}',
              style: const TextStyle(
                color: _terracotta,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            if (d.photos.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: d.photos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) => ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      d.photos[idx].url,
                      width: 120,
                      height: 92,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 120,
                        height: 92,
                        color: _bgCream,
                        child: const Icon(Icons.image_not_supported_outlined),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _bgCream,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _borderSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (d.description != null && d.description!.isNotEmpty) ...[
                    Text(
                      d.description!,
                      style: const TextStyle(fontSize: 13, color: _navy),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    '${tr('Location:', 'الموقع:')} ${d.area?.name ?? '-'}, ${d.governorate?.name ?? '-'}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: _mutedSlate,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${tr('Capacity:', 'السعة:')} ${d.maxGuests ?? '-'} ${tr('guests', 'ضيوف')} • ${d.bedrooms ?? '-'} ${tr('bedrooms', 'غرف')} • ${d.beds ?? '-'} ${tr('beds', 'أسرّة')} • ${d.bathrooms ?? '-'} ${tr('baths', 'حمّامات')}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: _mutedSlate,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${tr('Price:', 'السعر:')} ${d.nightlyPrice?.toStringAsFixed(0) ?? '-'} ${d.currency} / ${tr('night', 'ليلة')}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: _navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            if (canDecide) ...[
              const SizedBox(height: 16),
              Text(
                tr('Review Decision', 'قرار المراجعة'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _navy,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: <ButtonSegment<String>>[
                  ButtonSegment<String>(
                    value: 'APPROVED',
                    label: Text(tr('Approve', 'قبول')),
                  ),
                  ButtonSegment<String>(
                    value: 'NEEDS_CHANGES',
                    label: Text(tr('Changes', 'تعديلات')),
                  ),
                  ButtonSegment<String>(
                    value: 'REJECTED',
                    label: Text(tr('Reject', 'رفض')),
                  ),
                ],
                selected: <String>{_decision},
                onSelectionChanged: (set) {
                  setState(() => _decision = set.first);
                },
              ),
              if (_decision != 'APPROVED') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _reasonController,
                  maxLength: 255,
                  decoration: InputDecoration(
                    labelText: tr(
                      'Reason (e.g. INCOMPLETE_PHOTOS, POLICY_VIOLATION)',
                      'السبب (مثال: INCOMPLETE_PHOTOS)',
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: _decision == 'NEEDS_CHANGES'
                        ? tr(
                            'Admin Notes (Required for host)',
                            'ملاحظات الإدارة للمضيف (إلزامي)',
                          )
                        : tr(
                            'Admin Notes (Optional)',
                            'ملاحظات الإدارة (اختياري)',
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitDecision,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _decision == 'APPROVED'
                        ? const Color(0xFF197443)
                        : _decision == 'REJECTED'
                        ? const Color(0xFFB93838)
                        : _terracotta,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          tr('Confirm Decision', 'تأكيد القرار'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
