import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_apt/core/network/api_client.dart';
import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/features/contracts/domain/contract_model.dart';

class DownloadedContractPdf {
  final String filePath;
  final int sizeBytes;
  final bool validPdfHeader;

  const DownloadedContractPdf({
    required this.filePath,
    required this.sizeBytes,
    required this.validPdfHeader,
  });
}

class ContractApi {
  final ApiClient _client;

  const ContractApi(this._client);

  Future<List<ContractModel>> getContracts() async {
    final json = await _client.getJson('/api/hop-dong');
    final data = json['duLieu'];
    if (data is! List) {
      throw const ApiException(
        'Dữ liệu danh sách hợp đồng từ máy chủ không đúng định dạng.',
      );
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(ContractModel.fromJson)
        .toList();
  }

  Future<ContractModel> getContractDetail(int id) async {
    final json = await _client.getJson('/api/hop-dong/$id');
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được thông tin chi tiết hợp đồng.');
    }
    return ContractModel.fromJson(data);
  }

  Future<ContractModel> confirmContract(int id) async {
    final json = await _client.postJson('/api/hop-dong/$id/xac-nhan');
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được phản hồi xác nhận hợp đồng.');
    }
    return ContractModel.fromJson(data);
  }

  Future<DownloadedContractPdf> downloadContractPdf(
    int id, {
    required String fileName,
  }) async {
    final Uint8List bytes = await _client.getBytes('/api/hop-dong/$id/tai-lieu');
    final isPdf = bytes.length >= 5 &&
        bytes[0] == 0x25 && // %
        bytes[1] == 0x50 && // P
        bytes[2] == 0x44 && // D
        bytes[3] == 0x46 && // F
        bytes[4] == 0x2D; // -

    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final file = File('${Directory.systemTemp.path}/$safeName.pdf');
    await file.writeAsBytes(bytes, flush: true);

    return DownloadedContractPdf(
      filePath: file.path,
      sizeBytes: bytes.length,
      validPdfHeader: isPdf,
    );
  }
}
