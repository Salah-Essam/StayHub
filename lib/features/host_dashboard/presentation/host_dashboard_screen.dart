import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/features/auth/data/auth_service.dart';
import 'package:stayhub/features/host_dashboard/presentation/create_edit_listing_screen.dart';
import 'package:stayhub/features/listings/data/listings_api_service.dart';
import 'package:stayhub/features/listings/models/listing_models.dart';
import 'package:stayhub/features/listings/presentation/property_details_screen.dart';

class HostDashboardScreen extends StatefulWidget {
  const HostDashboardScreen({super.key});

  @override
  State<HostDashboardScreen> createState() => _HostDashboardScreenState();
}

class _HostDashboardScreenState extends State<HostDashboardScreen> {
  // Design tokens matching StayHub identity
  static const Color _bgCream = Color(0xFFF8F7F3);
  static const Color _bgWarm = Color(0xFFEFECE5);
  static const Color _navy = Color(0xFF112A46);
  static const Color _navyDeep = Color(0xFF0D2238);
  static const Color _terracotta = Color(0xFFC9694B);
  static const Color _borderSoft = Color(0xFFE9E6DE);
  static const Color _mutedSlate = Color(0xFF6E7A86);

  final ListingsApiService _api = ListingsApiService();

  List<ListingSummaryModel> _listings = <ListingSummaryModel>[];
  bool _isLoading = true;
  bool _isCreatingDraft = false;
  String? _errorMessage;
  String _selectedStatusFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    _loadMyListings();
  }

  Future<void> _loadMyListings() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items = await _api.getMyListings();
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
          'Failed to load your listings.',
          'تعذر تحميل قائمة عقاراتك حالياً.',
        ),
      );
      if (e is DioException && e.response?.statusCode == 403) {
        msg = tr(
          'You need an approved host account to access listings.',
          'تحتاج إلى توثيق حسابك كمضيف أولاً للوصول إلى العقارات.',
        );
      }
      setState(() {
        _errorMessage = msg;
        _isLoading = false;
      });
    }
  }

  Future<void> _createNewDraftAndOpen() async {
    if (_isCreatingDraft) return;
    final tr = AppLocaleController.tr;

    setState(() => _isCreatingDraft = true);

    try {
      final draft = await _api.createListingDraft();
      if (!mounted) return;
      setState(() => _isCreatingDraft = false);

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CreateEditListingScreen(
            listingId: draft.id,
            initialStatus: draft.status,
          ),
        ),
      );

      if (mounted) {
        _loadMyListings();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isCreatingDraft = false);

      String msg = AuthService.parseErrorMessage(
        e,
        fallback: tr(
          'Could not create a new listing draft.',
          'تعذر إنشاء مسودة عقار جديدة.',
        ),
      );

      if (e is DioException) {
        final code = e.response?.statusCode;
        if (code == 401) {
          msg = tr('Please sign in first.', 'يرجى تسجيل الدخول أولاً.');
        } else if (code == 403) {
          msg = tr(
            'Only approved hosts can create listings.',
            'المضيفون المعتمدون فقط يمكنهم إنشاء عقارات جديدة.',
          );
        }
      }

      _showSnack(msg, isError: true);
    }
  }

  Future<void> _openListingEditor(ListingSummaryModel item) async {
    final tr = AppLocaleController.tr;

    if (!item.isEditable) {
      _showSnack(
        tr(
          'Only DRAFT or NEEDS_CHANGES listings can be edited.',
          'يمكن تعديل العقار فقط عندما يكون في حالة مسودة أو مطلوب تعديلات.',
        ),
        isError: true,
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateEditListingScreen(
          listingId: item.id,
          initialStatus: item.status,
        ),
      ),
    );

    if (mounted) {
      _loadMyListings();
    }
  }

  Future<void> _showReviewHistorySheet(ListingSummaryModel item) async {
    final tr = AppLocaleController.tr;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: FutureBuilder<List<ListingReviewModel>>(
            future: _api.getListingReviews(item.id),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 180,
                  child: Center(
                    child: CircularProgressIndicator(color: _terracotta),
                  ),
                );
              }

              if (snapshot.hasError) {
                return SizedBox(
                  height: 160,
                  child: Center(
                    child: Text(
                      tr(
                        'Could not load review history.',
                        'تعذر تحميل سجل المراجعات.',
                      ),
                      style: const TextStyle(color: _mutedSlate),
                    ),
                  ),
                );
              }

              final reviews = snapshot.data ?? <ListingReviewModel>[];
              return Column(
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
                  const SizedBox(height: 16),
                  Text(
                    tr('Admin Review History', 'سجل مراجعات الإدارة'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (reviews.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        tr(
                          'No review decisions recorded yet.',
                          'لا توجد قرارات مراجعة مسجلة لهذا العقار حتى الآن.',
                        ),
                        style: const TextStyle(color: _mutedSlate),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 340),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: reviews.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, index) {
                          final r = reviews[index];
                          final badge = _statusBadgeStyle(r.decision);
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _bgCream,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _borderSoft),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: badge.bg,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        badge.label,
                                        style: TextStyle(
                                          color: badge.fg,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                    if (r.reviewedAt != null)
                                      Text(
                                        r.reviewedAt!.split('T').first,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: _mutedSlate,
                                        ),
                                      ),
                                  ],
                                ),
                                if (r.reason != null &&
                                    r.reason!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    '${tr('Reason:', 'السبب:')} ${r.reason}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: _navy,
                                    ),
                                  ),
                                ],
                                if (r.adminNotes != null &&
                                    r.adminNotes!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    r.adminNotes!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: _mutedSlate,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError ? const Color(0xFFB93838) : _navy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  ({String label, Color bg, Color fg}) _statusBadgeStyle(String status) {
    final tr = AppLocaleController.tr;
    switch (status.toUpperCase()) {
      case 'PUBLISHED':
      case 'APPROVED':
        return (
          label: tr('Published', 'منشور'),
          bg: const Color(0xFFE7F5EC),
          fg: const Color(0xFF197443),
        );
      case 'PENDING_REVIEW':
        return (
          label: tr('Pending Review', 'قيد المراجعة'),
          bg: const Color(0xFFFFF4D6),
          fg: const Color(0xFF946000),
        );
      case 'NEEDS_CHANGES':
        return (
          label: tr('Needs Changes', 'مطلوب تعديلات'),
          bg: const Color(0xFFFFEFE6),
          fg: const Color(0xFFC9694B),
        );
      case 'REJECTED':
        return (
          label: tr('Rejected', 'مرفوض'),
          bg: const Color(0xFFFDEAEA),
          fg: const Color(0xFFB93838),
        );
      case 'SUSPENDED':
        return (
          label: tr('Suspended', 'موقوف'),
          bg: const Color(0xFFECEFF3),
          fg: const Color(0xFF475569),
        );
      case 'DRAFT':
      default:
        return (
          label: tr('Draft', 'مسودة'),
          bg: const Color(0xFFF2ECE7),
          fg: _navy,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocaleController.tr;

    final int publishedCount = _listings
        .where((e) => e.status == 'PUBLISHED')
        .length;
    final int pendingCount = _listings
        .where((e) => e.status == 'PENDING_REVIEW')
        .length;
    final int actionNeededCount = _listings
        .where((e) => e.status == 'DRAFT' || e.status == 'NEEDS_CHANGES')
        .length;

    final List<ListingSummaryModel> filteredListings =
        _selectedStatusFilter == 'ALL'
        ? _listings
        : _listings.where((e) => e.status == _selectedStatusFilter).toList();

    return Scaffold(
      backgroundColor: _bgCream,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _navyDeep,
        foregroundColor: Colors.white,
        title: Text(
          tr('Host Dashboard', 'لوحة تحكم المضيف'),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: tr('Refresh', 'تحديث'),
            onPressed: _isLoading ? null : _loadMyListings,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isCreatingDraft ? null : _createNewDraftAndOpen,
        backgroundColor: _terracotta,
        foregroundColor: Colors.white,
        icon: _isCreatingDraft
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.add_home_work_rounded),
        label: Text(
          tr('New Listing', 'إضافة عقار جديد'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        color: _terracotta,
        onRefresh: _loadMyListings,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
          children: [
            // Summary Header Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_navyDeep, Color(0xFF1B3B5D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('YOUR PORTFOLIO', 'ملخص عقاراتك'),
                    style: const TextStyle(
                      color: Color(0xFFE8A085),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'Manage your listings & drafts',
                      'أدر عقاراتك والمسودات وطلبات المراجعة',
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _StatBox(
                        label: tr('Published', 'منشور'),
                        value: '$publishedCount',
                      ),
                      const SizedBox(width: 8),
                      _StatBox(
                        label: tr('In Review', 'قيد المراجعة'),
                        value: '$pendingCount',
                      ),
                      const SizedBox(width: 8),
                      _StatBox(
                        label: tr('Draft / Edit', 'مسودة / تعديل'),
                        value: '$actionNeededCount',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Status Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _StatusFilterChip(
                    label: tr(
                      'All (${_listings.length})',
                      'الكل (${_listings.length})',
                    ),
                    active: _selectedStatusFilter == 'ALL',
                    onTap: () => setState(() => _selectedStatusFilter = 'ALL'),
                  ),
                  const SizedBox(width: 8),
                  _StatusFilterChip(
                    label: tr('Draft', 'مسودة'),
                    active: _selectedStatusFilter == 'DRAFT',
                    onTap: () =>
                        setState(() => _selectedStatusFilter = 'DRAFT'),
                  ),
                  const SizedBox(width: 8),
                  _StatusFilterChip(
                    label: tr('Needs Changes', 'مطلوب تعديلات'),
                    active: _selectedStatusFilter == 'NEEDS_CHANGES',
                    onTap: () =>
                        setState(() => _selectedStatusFilter = 'NEEDS_CHANGES'),
                  ),
                  const SizedBox(width: 8),
                  _StatusFilterChip(
                    label: tr('Pending Review', 'قيد المراجعة'),
                    active: _selectedStatusFilter == 'PENDING_REVIEW',
                    onTap: () => setState(
                      () => _selectedStatusFilter = 'PENDING_REVIEW',
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusFilterChip(
                    label: tr('Published', 'منشور'),
                    active: _selectedStatusFilter == 'PUBLISHED',
                    onTap: () =>
                        setState(() => _selectedStatusFilter = 'PUBLISHED'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Body Content
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: CircularProgressIndicator(color: _terracotta),
                ),
              )
            else if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _borderSoft),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Color(0xFFB93838),
                      size: 36,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _navy, fontSize: 13.5),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _loadMyListings,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _navy,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(tr('Retry', 'إعادة المحاولة')),
                    ),
                  ],
                ),
              )
            else if (filteredListings.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _borderSoft),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: const BoxDecoration(
                        color: _bgWarm,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.home_work_outlined,
                        color: _terracotta,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr(
                        'No listings found here yet',
                        'لا توجد عقارات في هذا القسم حالياً',
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr(
                        'Start by creating a draft, completing its details, and submitting it for review.',
                        'ابدأ بإنشاء مسودة جديدة، ثم أكمل البيانات والصور والسعر وأرسلها للمراجعة.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: _mutedSlate,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _isCreatingDraft
                          ? null
                          : _createNewDraftAndOpen,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _terracotta,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(
                        tr('Create First Draft', 'إنشاء أول مسودة'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              )
            else
              ...filteredListings.map((item) {
                final badge = _statusBadgeStyle(item.status);
                final titleText =
                    (item.title != null && item.title!.trim().isNotEmpty)
                    ? item.title!
                    : tr(
                        'Untitled Draft #${item.id}',
                        'مسودة بدون عنوان #${item.id}',
                      );

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _borderSoft),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadiusDirectional.only(
                              topStart: Radius.circular(18),
                            ),
                            child: Container(
                              width: 104,
                              height: 98,
                              color: _bgWarm,
                              child:
                                  item.coverImageUrl != null &&
                                      item.coverImageUrl!.isNotEmpty
                                  ? Image.network(
                                      item.coverImageUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.apartment_rounded,
                                        color: _navy,
                                        size: 32,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.apartment_rounded,
                                      color: _navy,
                                      size: 32,
                                    ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: badge.bg,
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Text(
                                          badge.label,
                                          style: TextStyle(
                                            color: badge.fg,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        '#${item.id}',
                                        style: const TextStyle(
                                          color: _mutedSlate,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    titleText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: _navy,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.nightlyPrice != null
                                        ? tr(
                                            'EGP ${item.nightlyPrice!.toStringAsFixed(0)} / night',
                                            '${item.nightlyPrice!.toStringAsFixed(0)} ج.م / ليلة',
                                          )
                                        : tr(
                                            'Price not set yet',
                                            'لم يتم تحديد السعر بعد',
                                          ),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: _terracotta,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 1, color: _borderSoft),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            if (item.isEditable)
                              ElevatedButton.icon(
                                onPressed: () => _openListingEditor(item),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _navy,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(Icons.edit_rounded, size: 15),
                                label: Text(
                                  item.status == 'NEEDS_CHANGES'
                                      ? tr(
                                          'Fix & Resubmit',
                                          'تعديل وإعادة إرسال',
                                        )
                                      : tr('Continue Draft', 'استكمال المسودة'),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            if (item.status == 'PUBLISHED')
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => PropertyDetailsScreen(
                                        title: titleText,
                                        location: '',
                                        pricePerNight: (item.nightlyPrice ?? 0)
                                            .toStringAsFixed(0),
                                      ),
                                    ),
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _navy,
                                  side: const BorderSide(color: _navy),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 15,
                                ),
                                label: Text(
                                  tr('Preview', 'معاينة'),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: () => _showReviewHistorySheet(item),
                              icon: const Icon(
                                Icons.history_rounded,
                                size: 16,
                                color: _mutedSlate,
                              ),
                              label: Text(
                                tr('Reviews', 'سجل المراجعة'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: _mutedSlate,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;

  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _StatusFilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF112A46) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? const Color(0xFF112A46) : const Color(0xFFD8D3C9),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : const Color(0xFF26394C),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
