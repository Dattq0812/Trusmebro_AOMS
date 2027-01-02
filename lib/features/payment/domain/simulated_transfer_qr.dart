import 'package:flutter_apt/features/payment/domain/payment_model.dart';

String buildDemoTransferQr(PaymentModel payment) {
  String field(String id, String value) =>
      '$id${value.length.toString().padLeft(2, '0')}$value';

  final account = field('00', '000000') + field('01', '0000000000');
  final merchant =
      field('00', 'A000000727') +
      field('01', account) +
      field('02', 'QRIBFTTA');
  final amount = payment.soTien
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.?0+$'), '');
  final payload =
      '${field('00', '01')}${field('01', '12')}'
      '${field('38', merchant)}${field('53', '704')}${field('54', amount)}'
      '${field('58', 'VN')}${field('62', field('08', payment.maGiaoDich))}6304';
  var crc = 0xffff;
  for (final byte in payload.codeUnits) {
    crc ^= byte << 8;
    for (var i = 0; i < 8; i++) {
      crc = ((crc << 1) ^ ((crc & 0x8000) != 0 ? 0x1021 : 0)) & 0xffff;
    }
  }
  return '$payload${crc.toRadixString(16).padLeft(4, '0').toUpperCase()}';
}
