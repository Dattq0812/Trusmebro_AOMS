import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/apartments/presentation/apartments_provider.dart';
import 'package:flutter_apt/features/incidents/presentation/incidents_provider.dart';

class IncidentCreateScreen extends ConsumerStatefulWidget {
  const IncidentCreateScreen({super.key});

  @override
  ConsumerState<IncidentCreateScreen> createState() =>
      _IncidentCreateScreenState();
}

class _IncidentCreateScreenState extends ConsumerState<IncidentCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _customCategoryController = TextEditingController();

  int? _selectedApartmentId;
  String? _selectedCategory;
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
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _customCategoryController.dispose();
    super.dispose();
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
      await ref.read(incidentApiProvider).createIncident(
            canHoId: _selectedApartmentId!,
            tieuDe: _titleController.text.trim(),
            moTa: _descriptionController.text.trim(),
            danhMuc: category,
          );

      ref.invalidate(incidentsProvider);
      ref.invalidate(allIncidentsProvider);

      if (!mounted) return;
      showAppSnackBar(
        context,
        'Đã gửi báo cáo sự cố thành công.',
        isSuccess: true,
      );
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
    final apartmentsAsync = ref.watch(apartmentsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gửi báo cáo sự cố'),
      ),
      body: apartmentsAsync.when(
        loading: () => const LoadingView(message: 'Đang tải danh sách căn hộ...'),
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

          _selectedApartmentId ??= apartments.first.id;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Căn hộ gặp sự cố',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: _selectedApartmentId,
                    items: apartments
                        .map(
                          (apt) => DropdownMenuItem<int>(
                            value: apt.id,
                            child: Text(apt.displayLabel),
                          ),
                        )
                        .toList(),
                    onChanged: _isSubmitting
                        ? null
                        : (val) => setState(() => _selectedApartmentId = val),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.home_work_outlined),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Danh mục (tùy chọn)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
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
                  const Text(
                    'Tiêu đề sự cố',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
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
                  const Text(
                    'Mô tả chi tiết',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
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
