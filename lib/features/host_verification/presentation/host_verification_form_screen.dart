import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:stayhub/features/auth/data/auth_service.dart';
import 'package:stayhub/features/host_verification/models/host_verification_form_model.dart';
import 'package:stayhub/features/host_verification/presentation/pending_screen.dart';

class HostVerificationFormScreen extends StatefulWidget {
  final String? accessToken;
  final String? clarificationMessage;
  final bool shouldPrefillFromExisting;

  const HostVerificationFormScreen({
    super.key,
    this.accessToken,
    this.clarificationMessage,
    this.shouldPrefillFromExisting = false,
  });

  @override
  State<HostVerificationFormScreen> createState() =>
      _HostVerificationFormScreenState();
}

class _HostVerificationFormScreenState
    extends State<HostVerificationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _model = HostVerificationFormModel();
  final ImagePicker _picker = ImagePicker();

  Uint8List? _idFrontBytes;
  Uint8List? _idBackBytes;
  Uint8List? _selfieBytes;

  String? _existingIdFrontUrl;
  String? _existingIdBackUrl;
  String? _existingSelfieUrl;
  String? _activeNote;
  bool _isSubmitting = false;

  Dio _buildDio() {
    final headers = <String, dynamic>{'Accept': 'application/json'};
    if (widget.accessToken != null && widget.accessToken!.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer ${widget.accessToken!.trim()}';
    }

    return Dio(
      BaseOptions(
        baseUrl: AuthService.defaultBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: headers,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _activeNote = widget.clarificationMessage;
    if (widget.shouldPrefillFromExisting) {
      _loadExistingSubmission();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingSubmission() async {
    try {
      final response = await _buildDio().get('/host-verifications/me');
      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};

      if (!mounted) return;
      setState(() {
        if (data['full_name'] != null) {
          _nameController.text = data['full_name'].toString();
        }
        if (data['phone_number'] != null) {
          _phoneController.text = data['phone_number'].toString();
        }
        _existingIdFrontUrl = data['id_front_url']?.toString();
        _existingIdBackUrl = data['id_back_url']?.toString();
        _existingSelfieUrl = data['selfie_photo_url']?.toString();
        if ((_activeNote == null || _activeNote!.isEmpty) &&
            data['clarification_message'] != null) {
          _activeNote = data['clarification_message'].toString();
        }
      });
    } catch (_) {
      // إذا لم يكن هناك طلب سابق أو فشل الجلب، نكمل بشكل طبيعي
    }
  }

  Future<void> _pickImage(ImageSource source, {required String slot}) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 80,
    );
    if (pickedFile == null) return;

    final bytes = await pickedFile.readAsBytes();
    if (!mounted) return;

    setState(() {
      if (slot == 'id_front') {
        _model.idFront = pickedFile;
        _idFrontBytes = bytes;
      } else if (slot == 'id_back') {
        _model.idBack = pickedFile;
        _idBackBytes = bytes;
      } else if (slot == 'selfie') {
        _model.selfiePhoto = pickedFile;
        _selfieBytes = bytes;
      }
    });
  }

  Future<MultipartFile> _toMultipart(
    XFile file,
    Uint8List? bytes,
    String fallbackName,
  ) async {
    final fileName = file.name.isNotEmpty ? file.name : fallbackName;
    if (kIsWeb || bytes != null) {
      final dataBytes = bytes ?? await file.readAsBytes();
      return MultipartFile.fromBytes(dataBytes, filename: fileName);
    }
    return MultipartFile.fromFile(file.path, filename: fileName);
  }

  Future<void> _submitForm() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    _formKey.currentState!.save();
    _model.fullName = _nameController.text.trim();
    _model.phoneNumber = _phoneController.text.trim();

    if (!_model.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('برجاء إدخال البيانات ورفع جميع الصور الثلاث المطلوبة'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          const Center(child: CircularProgressIndicator(color: Colors.teal)),
    );

    try {
      final formData = FormData.fromMap({
        'full_name': _model.fullName,
        'phone_number': _model.phoneNumber,
        'id_front': await _toMultipart(
          _model.idFront!,
          _idFrontBytes,
          'id_front.jpg',
        ),
        'id_back': await _toMultipart(
          _model.idBack!,
          _idBackBytes,
          'id_back.jpg',
        ),
        'selfie_photo': await _toMultipart(
          _model.selfiePhoto!,
          _selfieBytes,
          'selfie_photo.jpg',
        ),
      });

      Map<String, dynamic>? faceMatchResult;
      final dio = _buildDio();
      final response = await dio.post('/host-verifications', data: formData);

      final createdData = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : <String, dynamic>{};
      final verificationId = createdData['id']?.toString();
      if (verificationId != null && verificationId.isNotEmpty) {
        try {
          final faceMatchForm = FormData.fromMap({
            'id_front': await _toMultipart(
              _model.idFront!,
              _idFrontBytes,
              'id_front.jpg',
            ),
            'selfie_photo': await _toMultipart(
              _model.selfiePhoto!,
              _selfieBytes,
              'selfie_photo.jpg',
            ),
          });
          final fmResponse = await dio.post(
            '/host-verifications/$verificationId/face-match',
            data: faceMatchForm,
          );
          if (fmResponse.data is Map<String, dynamic>) {
            faceMatchResult = fmResponse.data as Map<String, dynamic>;
          }
        } catch (_) {
          // لا نوقف نجاح إرسال طلب التوثيق إذا كان face-match يُنفذ تلقائياً في الباك إند
        }
      }

      if (!mounted) return;
      Navigator.pop(context);
      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم إرسال طلب التوثيق بنجاح وهو قيد المراجعة!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PendingScreen(
            accessToken: widget.accessToken,
            faceMatchResult: faceMatchResult,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      setState(() => _isSubmitting = false);

      final errorMsg = AuthService.parseErrorMessage(
        e,
        fallback: 'حدث خطأ أثناء إرسال طلب التوثيق.',
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMsg), backgroundColor: Colors.red.shade700),
      );
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.teal.shade700),
      filled: true,
      fillColor: const Color(0xFFF6F8F8),
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.teal, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.red.shade300),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.red.shade400, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F8),
      appBar: AppBar(
        title: const Text(
          'توثيق حساب المضيف',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // شريط الملاحظات (إن وجد)
              if (_activeNote != null && _activeNote!.trim().isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.shade300),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: Colors.amber.shade800),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _activeNote!,
                          style: TextStyle(
                            color: Colors.amber.shade900,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // بطاقة البيانات الشخصية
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
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: Colors.teal,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'البيانات الشخصية',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _nameController,
                      decoration: _inputDecoration(
                        label: 'الاسم بالكامل (مطابق للهوية)',
                        icon: Icons.badge_outlined,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'برجاء إدخال الاسم بالكامل';
                        }
                        if (value.trim().length > 150) {
                          return 'الاسم يجب ألا يتجاوز 150 حرفاً';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: _inputDecoration(
                        label: 'رقم الهاتف',
                        icon: Icons.phone_iphone_rounded,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'برجاء إدخال رقم الهاتف';
                        }
                        if (value.trim().length > 30) {
                          return 'رقم الهاتف يجب ألا يتجاوز 30 حرفاً';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // بطاقة رفع المستندات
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
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.document_scanner_outlined,
                            color: Colors.teal,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'المستندات الرسمية (يجب رفع الصور الثلاث)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // وجه البطاقة (أبعاد بطاقة حقيقية 1.58:1)
                    _ImageUploadCard(
                      title: 'وجه البطاقة الشخصية',
                      selectedFile: _model.idFront,
                      previewBytes: _idFrontBytes,
                      existingUrl: _existingIdFrontUrl,
                      aspectRatio: 1.58,
                      onTap: () =>
                          _pickImage(ImageSource.gallery, slot: 'id_front'),
                    ),
                    const SizedBox(height: 16),

                    // ظهر البطاقة (أبعاد بطاقة حقيقية 1.58:1)
                    _ImageUploadCard(
                      title: 'ظهر البطاقة الشخصية',
                      selectedFile: _model.idBack,
                      previewBytes: _idBackBytes,
                      existingUrl: _existingIdBackUrl,
                      aspectRatio: 1.58,
                      onTap: () =>
                          _pickImage(ImageSource.gallery, slot: 'id_back'),
                    ),
                    const SizedBox(height: 16),

                    // صورة السيلفي (مربعة 1:1) - وتوضع في المنتصف لتكون أصغر وأكثر واقعية
                    Center(
                      child: SizedBox(
                        width: 200,
                        child: _ImageUploadCard(
                          title: 'صورة شخصية حية (سيلفي)',
                          selectedFile: _model.selfiePhoto,
                          previewBytes: _selfieBytes,
                          existingUrl: _existingSelfieUrl,
                          icon: Icons.camera_alt_outlined,
                          aspectRatio: 1.0,
                          onTap: () => _pickImage(
                            kIsWeb ? ImageSource.gallery : ImageSource.camera,
                            slot: 'selfie',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // زر الإرسال
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.4,
                          ),
                        )
                      : const Text(
                          'إرسال طلب التوثيق',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImageUploadCard extends StatelessWidget {
  final String title;
  final XFile? selectedFile;
  final Uint8List? previewBytes;
  final String? existingUrl;
  final IconData icon;
  final double aspectRatio;
  final VoidCallback onTap;

  const _ImageUploadCard({
    required this.title,
    this.selectedFile,
    this.previewBytes,
    this.existingUrl,
    this.icon = Icons.photo_library_outlined,
    this.aspectRatio = 1.58,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasNewImage = selectedFile != null || previewBytes != null;

    Widget? imageWidget;
    if (previewBytes != null) {
      imageWidget = Image.memory(
        previewBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
      );
    } else if (selectedFile != null && kIsWeb) {
      imageWidget = Image.network(
        selectedFile!.path,
        fit: BoxFit.cover,
        width: double.infinity,
      );
    } else if (existingUrl != null && existingUrl!.isNotEmpty) {
      imageWidget = Image.network(
        existingUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (_, __, ___) => Center(
          child: Text(
            'تعذر معاينة الصورة السابقة\nيرجى رفع صورة جديدة',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: aspectRatio,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: hasNewImage ? Colors.green.shade400 : Colors.grey.shade300,
              width: hasNewImage ? 2 : 1.5,
            ),
            borderRadius: BorderRadius.circular(14),
            color: const Color(0xFFF6F8F8),
          ),
          child: imageWidget != null
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: imageWidget,
                    ),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.teal.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 24, color: Colors.teal),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.grey.shade800,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'اضغط للرفع',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
