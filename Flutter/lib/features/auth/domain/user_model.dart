import 'package:flutter_apt/core/utils/formatters.dart';

class UserModel {
  final int id;
  final String email;
  final String hoTen;
  final String? sdt;
  final String vaiTro;

  const UserModel({
    required this.id,
    required this.email,
    required this.hoTen,
    this.sdt,
    required this.vaiTro,
  });

  bool get isResident => vaiTro == 'CU_DAN';

  String get vaiTroLabel => switch (vaiTro) {
        'CU_DAN' => 'Cư dân',
        'QUAN_LY' => 'Ban quản lý',
        'KY_THUAT' => 'Kỹ thuật viên',
        _ => vaiTro,
      };

  factory UserModel.fromJson(Map<String, dynamic> json, {String fallbackEmail = ''}) {
    return UserModel(
      id: parseInt(json['id']),
      email: (json['email'] ?? fallbackEmail).toString(),
      hoTen: (json['hoTen'] ?? '').toString(),
      sdt: json['sdt']?.toString(),
      vaiTro: (json['vaiTro'] ?? '').toString(),
    );
  }
}

class LoginResponse {
  final String token;
  final UserModel user;

  const LoginResponse({
    required this.token,
    required this.user,
  });
}
