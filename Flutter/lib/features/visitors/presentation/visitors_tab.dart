import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/apartments/domain/apartment_model.dart';
import 'package:flutter_apt/features/apartments/presentation/apartments_provider.dart';
import 'package:flutter_apt/features/visitors/domain/visitor_model.dart';
import 'package:flutter_apt/features/visitors/presentation/visitors_provider.dart';

class VisitorsTab extends ConsumerWidget {
  const VisitorsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitorsAsync = ref.watch(visitorsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(visitorsProvider);
        await ref.read(visitorsProvider.future);
      },
      child: visitorsAsync.when(
        loading: () =>
            const LoadingView(message: 'Đang tải danh sách khách thăm...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(visitorsProvider),
        ),
        data: (visitors) {
          if (visitors.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 60),
                EmptyStateView(
                  icon: Icons.badge_outlined,
                  title: 'Chưa có lượt khai báo khách thăm',
                  subtitle:
                      'Đăng ký trước thông tin khách đến thăm căn hộ để bảo vệ hỗ trợ đón tiếp nhanh chóng.',
                  action: ElevatedButton.icon(
                    onPressed: () => showCreateVisitorSheet(context, ref),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('Khai báo khách thăm'),
                  ),
                ),
              ],
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
            itemCount: visitors.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _VisitorCard(visitor: visitors[index]),
          );
        },
      ),
    );
  }
}

class _VisitorCard extends StatelessWidget {
  final VisitorModel visitor;

  const _VisitorCard({required this.visitor});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_pin_rounded,
                    color: AppTheme.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visitor.tenKhach,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navy,
                        ),
                      ),
                      if (visitor.maCanHo != null)
                        Text(
                          'Căn hộ ${visitor.maCanHo}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                if (visitor.giayTo != null && visitor.giayTo!.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      visitor.giayTo!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            InfoRow(
              label: 'Thời gian đến',
              value: formatDateTime(visitor.batDau),
            ),
            InfoRow(
              label: 'Thời gian đi',
              value: formatDateTime(visitor.ketThuc),
            ),
            if (visitor.ghiChu != null && visitor.ghiChu!.isNotEmpty)
              InfoRow(label: 'Ghi chú', value: visitor.ghiChu!),
          ],
        ),
      ),
    );
  }
}

Future<void> showCreateVisitorSheet(BuildContext context, WidgetRef ref) async {
  final apartments = await ref.read(apartmentsProvider.future).catchError((_) {
    return <ApartmentModel>[];
  });

  if (!context.mounted) return;
  if (apartments.isEmpty) {
    showAppSnackBar(
      context,
      'Bạn chưa có căn hộ nào được gắn để khai báo khách thăm.',
      isError: true,
    );
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _CreateVisitorSheet(),
  );
}

class _CreateVisitorSheet extends ConsumerStatefulWidget {
  const _CreateVisitorSheet();

  @override
  ConsumerState<_CreateVisitorSheet> createState() =>
      _CreateVisitorSheetState();
}

class _CreateVisitorSheetState extends ConsumerState<_CreateVisitorSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _idDocController = TextEditingController();
  final _noteController = TextEditingController();

  int? _apartmentId;
  late DateTime _startDateTime;
  late DateTime _endDateTime;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().add(const Duration(minutes: 30));
    _startDateTime = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    _endDateTime = _startDateTime.add(const Duration(hours: 2));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _idDocController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final current = isStart ? _startDateTime : _endDateTime;
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: current.isBefore(now) ? now : current,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (pickedTime == null || !mounted) return;

    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() {
      if (isStart) {
        _startDateTime = combined;
        if (!_endDateTime.isAfter(_startDateTime)) {
          _endDateTime = _startDateTime.add(const Duration(hours: 2));
        }
      } else {
        _endDateTime = combined;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _apartmentId == null) return;
    if (_startDateTime.isBefore(DateTime.now())) {
      showAppSnackBar(
        context,
        'Thời gian bắt đầu không được ở quá khứ.',
        isError: true,
      );
      return;
    }
    if (!_endDateTime.isAfter(_startDateTime)) {
      showAppSnackBar(
        context,
        'Thời gian kết thúc phải sau thời gian bắt đầu.',
        isError: true,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref.read(visitorApiProvider).createVisitor(
            canHoId: _apartmentId!,
            tenKhach: _nameController.text.trim(),
            giayTo: _idDocController.text.trim(),
            batDau: _startDateTime,
            ketThuc: _endDateTime,
            ghiChu: _noteController.text.trim(),
          );
      ref.invalidate(visitorsProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppSnackBar(
        context,
        'Đã khai báo khách thăm thành công.',
        isSuccess: true,
      );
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
    final apartments = ref.watch(apartmentsProvider).value ?? [];
    if (apartments.isNotEmpty) {
      _apartmentId ??= apartments.first.id;
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Khai báo khách thăm',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _apartmentId,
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
                    : (val) => setState(() => _apartmentId = val),
                decoration: const InputDecoration(
                  labelText: 'Căn hộ',
                  prefixIcon: Icon(Icons.home_work_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                enabled: !_isSubmitting,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Họ tên khách *',
                  hintText: 'VD: Trần Văn B',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Vui lòng nhập họ tên khách';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _idDocController,
                enabled: !_isSubmitting,
                maxLength: 50,
                decoration: const InputDecoration(
                  labelText: 'CCCD / Giấy tờ (tùy chọn)',
                  hintText: 'Số CCCD hoặc biển số xe',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _DateTimeBox(
                      label: 'Bắt đầu',
                      value: formatDateTime(_startDateTime),
                      onTap: _isSubmitting
                          ? null
                          : () => _pickDateTime(isStart: true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DateTimeBox(
                      label: 'Kết thúc',
                      value: formatDateTime(_endDateTime),
                      onTap: _isSubmitting
                          ? null
                          : () => _pickDateTime(isStart: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                enabled: !_isSubmitting,
                maxLines: 2,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú (tùy chọn)',
                  hintText: 'VD: Người thân đến chơi cuối tuần',
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Xác nhận khai báo'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateTimeBox extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _DateTimeBox({
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
