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
      builder: (context) => const Center(child: CircularProgressIndicator()),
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

      final dio = _buildDio();
      final response = await dio.post('/host-verifications', data: formData);

      // محاولة تشغيل face-match إذا أرجع السيرفر id للطلب وأمكن الإرسال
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
          await dio.post(
            '/host-verifications/$verificationId/face-match',
            data: faceMatchForm,
          );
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
          builder: (_) => PendingScreen(accessToken: widget.accessToken),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('توثيق حساب المضيف'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_activeNote != null && _activeNote!.trim().isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.amber.shade700),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.amber),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _activeNote!,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const Text(
                'البيانات الشخصية',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'الاسم بالكامل (مطابق للهوية)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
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
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'رقم الهاتف',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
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
              const SizedBox(height: 24),
              const Text(
                'رفع المستندات الرسمية (يجب رفع الصور الثلاث)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _ImageUploadCard(
                title: 'وجه البطاقة الشخصية (ID Front)',
                selectedFile: _model.idFront,
                previewBytes: _idFrontBytes,
                existingUrl: _existingIdFrontUrl,
                onTap: () => _pickImage(ImageSource.gallery, slot: 'id_front'),
              ),
              const SizedBox(height: 12),
              _ImageUploadCard(
                title: 'ظهر البطاقة الشخصية (ID Back)',
                selectedFile: _model.idBack,
                previewBytes: _idBackBytes,
                existingUrl: _existingIdBackUrl,
                onTap: () => _pickImage(ImageSource.gallery, slot: 'id_back'),
              ),
              const SizedBox(height: 12),
              _ImageUploadCard(
                title: 'صورة شخصية حية (Selfie)',
                selectedFile: _model.selfiePhoto,
                previewBytes: _selfieBytes,
                existingUrl: _existingSelfieUrl,
                icon: Icons.camera_alt,
                onTap: () => _pickImage(
                  kIsWeb ? ImageSource.gallery : ImageSource.camera,
                  slot: 'selfie',
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                  ),
                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'إرسال طلب التوثيق',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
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
  final VoidCallback onTap;

  const _ImageUploadCard({
    required this.title,
    this.selectedFile,
    this.previewBytes,
    this.existingUrl,
    this.icon = Icons.photo_library,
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
        errorBuilder: (_, __, ___) => const Center(
          child: Text('تعذر معاينة الصورة السابقة — يرجى رفع صورة جديدة'),
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 125,
        width: double.infinity,
        decoration: BoxDecoration(
          border: Border.all(
            color: hasNewImage ? Colors.green : Colors.grey.shade400,
            width: hasNewImage ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
          color: Colors.grey.shade50,
        ),
        child: imageWidget != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: imageWidget,
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 36, color: Colors.grey.shade600),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
