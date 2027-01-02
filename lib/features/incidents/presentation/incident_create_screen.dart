import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/apartments/presentation/apartment_dropdown.dart';
import 'package:flutter_apt/features/apartments/presentation/apartments_provider.dart';
import 'package:flutter_apt/features/incidents/domain/incident_models.dart';
import 'package:flutter_apt/features/incidents/presentation/incidents_provider.dart';

class IncidentCreateScreen extends ConsumerStatefulWidget {
  final int? initialApartmentId;

  const IncidentCreateScreen({
    super.key,
    this.initialApartmentId,
  });

  @override
  ConsumerState<IncidentCreateScreen> createState() =>
      _IncidentCreateScreenState();
}

class _IncidentCreateScreenState extends ConsumerState<IncidentCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _customCategoryController = TextEditingController();
  final _imagePicker = ImagePicker();

  int? _selectedApartmentId;
  String? _selectedCategory;
  String _selectedLocation = 'CAN_HO';
  Uint8List? _photoBytes;
  String? _photoMime;
  String? _photoName;
  bool _isSubmitting = false;

  static const _categories = [
    'Điện',
    'Nước',
    'Thang máy',
    'Điều hòa',
    'An ninh',
    'Vệ sinh',
    'Khác',
  ];

  @override
  void initState() {
    super.initState();
    _selectedApartmentId = widget.initialApartmentId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _customCategoryController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.length > maxIncidentPhotoBytes) {
        showAppSnackBar(
          context,
          'Ảnh vượt quá dung lượng tối đa 5 MB. Vui lòng chọn ảnh nhẹ hơn.',
          isError: true,
        );
        return;
      }
      final mime = detectSupportedImageMime(bytes);
      if (mime == null) {
        showAppSnackBar(
          context,
          'Định dạng ảnh không hỗ trợ. Chỉ chấp nhận JPEG, PNG hoặc WebP.',
          isError: true,
        );
        return;
      }
      setState(() {
        _photoBytes = bytes;
        _photoMime = mime;
        _photoName = picked.name;
      });
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Không thể chọn ảnh: $e',
        isError: true,
      );
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_selectedApartmentId == null) {
      showAppSnackBar(context, 'Vui lòng chọn căn hộ.', isError: true);
      return;
    }

    String? category = _selectedCategory;
    if (category == 'Khác') {
      final custom = _customCategoryController.text.trim();
      category = custom.isEmpty ? 'Khác' : custom;
    }

    setState(() => _isSubmitting = true);
    try {
      final api = ref.read(incidentApiProvider);
      final created = await api.createIncident(
        canHoId: _selectedApartmentId!,
        tieuDe: _titleController.text.trim(),
        moTa: _descriptionController.text.trim(),
        danhMuc: category,
        viTri: _selectedLocation,
      );

      String? photoWarning;
      if (_photoBytes != null && _photoMime != null) {
        try {
          await api.uploadIncidentPhoto(
            incidentId: created.id,
            bytes: _photoBytes!,
            contentType: _photoMime!,
          );
        } on ApiException catch (e) {
          photoWarning = e.displayMessage;
        } catch (e) {
          photoWarning = e.toString();
        }
      }

      ref.invalidate(incidentsProvider);
      ref.invalidate(allIncidentsProvider);

      if (!mounted) return;
      if (photoWarning != null) {
        showAppSnackBar(
          context,
          'Đã tạo sự cố #${created.id} nhưng chưa tải được ảnh ($photoWarning). Bạn có thể thử thêm ảnh lại trong chi tiết sự cố.',
          isError: true,
        );
      } else {
        showAppSnackBar(
          context,
          _photoBytes != null
              ? 'Đã gửi báo cáo sự cố kèm ảnh thành công.'
              : 'Đã gửi báo cáo sự cố thành công.',
          isSuccess: true,
        );
      }
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.displayMessage, isError: true);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final apartmentsAsync = ref.watch(apartmentsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gửi báo cáo sự cố'),
      ),
      body: apartmentsAsync.when(
        loading: () =>
            const LoadingView(message: 'Đang tải danh sách căn hộ...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(apartmentsProvider),
        ),
        data: (apartments) {
          if (apartments.isEmpty) {
            return const EmptyStateView(
              icon: Icons.home_work_outlined,
              title: 'Chưa có căn hộ được gắn',
              subtitle:
                  'Bạn cần được gắn ít nhất một căn hộ để có thể gửi báo cáo sự cố.',
            );
          }

          if (_selectedApartmentId == null ||
              !apartments.any((a) => a.id == _selectedApartmentId)) {
            _selectedApartmentId = apartments.first.id;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Căn hộ báo sự cố',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ApartmentDropdownField(
                    apartments: apartments,
                    selectedId: _selectedApartmentId,
                    onChanged: _isSubmitting
                        ? null
                        : (val) => setState(() => _selectedApartmentId = val),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Vị trí xảy ra sự cố',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: IncidentModel.locationOptions.map((option) {
                      final (code, label) = option;
                      return ChoiceChip(
                        label: Text(label),
                        selected: _selectedLocation == code,
                        onSelected: _isSubmitting
                            ? null
                            : (_) => setState(() => _selectedLocation = code),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Danh mục (tùy chọn)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _categories.map((cat) {
                      final selected = _selectedCategory == cat;
                      return ChoiceChip(
                        label: Text(cat),
                        selected: selected,
                        onSelected: _isSubmitting
                            ? null
                            : (isOn) => setState(
                                  () => _selectedCategory = isOn ? cat : null,
                                ),
                      );
                    }).toList(),
                  ),
                  if (_selectedCategory == 'Khác') ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _customCategoryController,
                      enabled: !_isSubmitting,
                      maxLength: 50,
                      decoration: const InputDecoration(
                        hintText: 'Nhập danh mục cụ thể (tối đa 50 ký tự)',
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    'Tiêu đề sự cố',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _titleController,
                    enabled: !_isSubmitting,
                    maxLength: 150,
                    decoration: const InputDecoration(
                      hintText: 'VD: Rò rỉ ống nước nhà vệ sinh',
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) {
                        return 'Vui lòng nhập tiêu đề sự cố';
                      }
                      if (text.length > 150) {
                        return 'Tiêu đề tối đa 150 ký tự';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Mô tả chi tiết',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _descriptionController,
                    enabled: !_isSubmitting,
                    maxLines: 5,
                    maxLength: 5000,
                    decoration: const InputDecoration(
                      hintText:
                          'Mô tả vị trí, mức độ hư hỏng và thời điểm thuận tiện để kỹ thuật viên kiểm tra...',
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) {
                        return 'Vui lòng nhập mô tả chi tiết';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Ảnh hiện trường (tùy chọn, tối đa 5 MB)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_photoBytes != null) ...[
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            _photoBytes!,
                            width: double.infinity,
                            height: 200,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: IconButton.filled(
                            tooltip: 'Xóa ảnh đã chọn',
                            onPressed: _isSubmitting
                                ? null
                                : () => setState(() {
                                      _photoBytes = null;
                                      _photoMime = null;
                                      _photoName = null;
                                    }),
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                        ),
                      ],
                    ),
                    if (_photoName != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '$_photoName (${(_photoBytes!.length / 1024).toStringAsFixed(0)} KB)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                  ],
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _isSubmitting
                            ? null
                            : () => _pickPhoto(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Chụp ảnh'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isSubmitting
                            ? null
                            : () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Chọn từ thư viện'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text('GỬI BÁO CÁO SỰ CỐ'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
