import 'package:image_picker/image_picker.dart';

class HostVerificationFormModel {
  String fullName;
  String phoneNumber;
  XFile? idFront;
  XFile? idBack;
  XFile? selfiePhoto;

  HostVerificationFormModel({
    this.fullName = '',
    this.phoneNumber = '',
    this.idFront,
    this.idBack,
    this.selfiePhoto,
  });

  bool get isValid =>
      fullName.trim().isNotEmpty &&
      fullName.trim().length <= 150 &&
      phoneNumber.trim().isNotEmpty &&
      phoneNumber.trim().length <= 30 &&
      idFront != null &&
      idBack != null &&
      selfiePhoto != null;
}
