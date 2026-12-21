import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/apartments/domain/apartment_model.dart';
import 'package:flutter_apt/features/apartments/presentation/apartment_dropdown.dart';
import 'package:flutter_apt/features/apartments/presentation/apartments_provider.dart';
import 'package:flutter_apt/features/services/domain/service_models.dart';
import 'package:flutter_apt/features/services/presentation/services_provider.dart';
import 'package:flutter_apt/features/visitors/presentation/visitors_tab.dart';

class ServicesScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const ServicesScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && mounted) {
        setState(() {});
      }
    });
  }

  @override
  void didUpdateWidget(covariant ServicesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      final target = widget.initialTab.clamp(0, 3);
      if (_tabController.index != target) {
        _tabController.animateTo(target);
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Widget? _buildFab() {
    final colors = context.appColors;
    return switch (_tabController.index) {
      1 => FloatingActionButton.extended(
          onPressed: () => _showCreateElevatorSheet(context, ref),
          backgroundColor: colors.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.elevator_outlined),
          label: const Text('Đăng ký thang máy'),
        ),
      2 => FloatingActionButton.extended(
          onPressed: () => showCreateVisitorSheet(context, ref),
          backgroundColor: colors.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('Khai báo khách'),
        ),
      3 => FloatingActionButton.extended(
          onPressed: () => _showCreateServiceSheet(context, ref),
          backgroundColor: colors.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Đăng ký dịch vụ'),
        ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tiện ích & Dịch vụ'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: colors.primary,
          unselectedLabelColor: colors.textSecondary,
          indicatorColor: colors.primary,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          tabs: const [
            Tab(text: 'Tiện ích'),
            Tab(text: 'Thang máy'),
            Tab(text: 'Khách thăm'),
            Tab(text: 'Dịch vụ'),
          ],
        ),
      ),
      floatingActionButton: _buildFab(),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _FacilitiesTab(),
          _ElevatorTab(),
          VisitorsTab(),
          _ServiceRegistrationsTab(),
        ],
      ),
    );
  }
}

class _FacilitiesTab extends ConsumerStatefulWidget {
  const _FacilitiesTab();

  @override
  ConsumerState<_FacilitiesTab> createState() => _FacilitiesTabState();
}

class _FacilitiesTabState extends ConsumerState<_FacilitiesTab> {
  String _bookingFilter = 'ALL'; // ALL | UPCOMING | CANCELLED

  Future<void> _showBookDialog(
    BuildContext context,
    FacilityModel facility,
    FacilitySlotModel slot,
  ) async {
    int quantity = 1;
    bool isSubmitting = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final colors = context.appColors;
            return AlertDialog(
              title: Text('Đặt ${facility.ten}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatTimeRange(slot.batDau, slot.ketThuc),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: colors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Còn trống: ${slot.conTrong}/${slot.sucChua} chỗ',
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Số lượng chỗ:',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: (!isSubmitting && quantity > 1)
                                ? () => setDialogState(() => quantity -= 1)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text(
                            '$quantity',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          IconButton(
                            onPressed:
                                (!isSubmitting && quantity < slot.conTrong)
                                    ? () => setDialogState(() => quantity += 1)
                                    : null,
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          setDialogState(() => isSubmitting = true);
                          try {
                            final booking = await ref
                                .read(serviceApiProvider)
                                .bookFacility(
                                  facilityId: facility.id,
                                  khungGioId: slot.id,
                                  soLuong: quantity,
                                  facilityName: facility.ten,
                                  slotSummary:
                                      formatTimeRange(slot.batDau, slot.ketThuc),
                                  batDau: slot.batDau,
                                  ketThuc: slot.ketThuc,
                                );
                            await ref
                                .read(myFacilityBookingsProvider.notifier)
                                .addBooking(booking);
                            ref.invalidate(facilitiesProvider);
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }
                            if (mounted) {
                              showAppSnackBar(
                                this.context,
                                'Đặt chỗ thành công! Mã lượt đặt #${booking.id}.',
                                isSuccess: true,
                              );
                            }
                          } on ApiException catch (e) {
                            setDialogState(() => isSubmitting = false);
                            if (mounted) {
                              showAppSnackBar(
                                this.context,
                                e.displayMessage,
                                isError: true,
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isSubmitting = false);
                            if (mounted) {
                              showAppSnackBar(
                                this.context,
                                e.toString(),
                                isError: true,
                              );
                            }
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Xác nhận đặt'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmAndCancelBooking(int bookingId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hủy lượt đặt tiện ích'),
        content: Text('Bạn có chắc muốn hủy lượt đặt #$bookingId?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Giữ lại'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.appColors.danger,
            ),
            child: const Text('Hủy đặt'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _cancelBooking(bookingId);
  }

  Future<void> _cancelBooking(int bookingId) async {
    try {
      await ref.read(serviceApiProvider).cancelFacilityBooking(bookingId);
      await ref
          .read(myFacilityBookingsProvider.notifier)
          .markCancelled(bookingId);
      ref.invalidate(facilitiesProvider);
      if (mounted) {
        showAppSnackBar(
          context,
          'Đã hủy lượt đặt #$bookingId thành công.',
          isSuccess: true,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        showAppSnackBar(context, e.displayMessage, isError: true);
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, e.toString(), isError: true);
      }
    }
  }

  Future<void> _showCancelByIdDialog() async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hủy lượt đặt theo mã'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Mã lượt đặt (ID)',
              hintText: 'VD: 12',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Đóng'),
            ),
            ElevatedButton(
              onPressed: () async {
                final id = int.tryParse(controller.text.trim());
                if (id == null || id <= 0) {
                  showAppSnackBar(
                    context,
                    'Mã lượt đặt không hợp lệ.',
                    isError: true,
                  );
                  return;
                }
                Navigator.of(dialogContext).pop();
                await _cancelBooking(id);
              },
              child: const Text('Hủy lượt đặt'),
            ),
          ],
        );
      },
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final facilitiesAsync = ref.watch(facilitiesProvider);
    final allBookings = ref.watch(myFacilityBookingsProvider);

    final filteredBookings = switch (_bookingFilter) {
      'UPCOMING' => allBookings.where((b) => b.isUpcoming).toList(),
      'CANCELLED' => allBookings.where((b) => b.isCancelled).toList(),
      _ => allBookings,
    };

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(facilitiesProvider);
        await Future.wait([
          ref.read(facilitiesProvider.future),
          ref.read(myFacilityBookingsProvider.notifier).refresh(),
        ]);
      },
      child: facilitiesAsync.when(
        loading: () =>
            const LoadingView(message: 'Đang tải danh sách tiện ích...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(facilitiesProvider),
        ),
        data: (facilities) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              // Persistent "Lịch đặt của tôi" section
              Row(
                children: [
                  Expanded(
                    child: SectionHeader(
                      title: 'Lịch đặt của tôi (${allBookings.length})',
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _showCancelByIdDialog,
                    icon: const Icon(Icons.cancel_outlined, size: 17),
                    label: const Text('Hủy theo mã'),
                  ),
                ],
              ),
              if (allBookings.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('Tất cả'),
                      selected: _bookingFilter == 'ALL',
                      onSelected: (_) =>
                          setState(() => _bookingFilter = 'ALL'),
                    ),
                    ChoiceChip(
                      label: const Text('Sắp tới'),
                      selected: _bookingFilter == 'UPCOMING',
                      onSelected: (_) =>
                          setState(() => _bookingFilter = 'UPCOMING'),
                    ),
                    ChoiceChip(
                      label: const Text('Đã hủy'),
                      selected: _bookingFilter == 'CANCELLED',
                      onSelected: (_) =>
                          setState(() => _bookingFilter = 'CANCELLED'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (filteredBookings.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'Không có lượt đặt nào trong bộ lọc này.',
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  ...filteredBookings.map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        color: b.isCancelled
                            ? colors.surface
                            : colors.primarySoft.withValues(alpha: 0.45),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '#${b.id} • ${b.facilityName ?? 'Tiện ích'}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: colors.navy,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusBadge(code: b.trangThai),
                                ],
                              ),
                              if (b.slotSummary != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  b.slotSummary!,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Số lượng: ${b.soLuong} chỗ'
                                      '${b.taoLuc != null ? ' • Đặt lúc ${formatDateTime(b.taoLuc)}' : ''}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  if (b.canCancel)
                                    TextButton(
                                      onPressed: () =>
                                          _confirmAndCancelBooking(b.id),
                                      style: TextButton.styleFrom(
                                        foregroundColor: colors.danger,
                                      ),
                                      child: const Text('Hủy đặt'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
              ] else
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 16),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'Chưa có lượt đặt nào được lưu. Khi bạn đặt chỗ tiện ích bên dưới, lịch đặt sẽ được lưu lại tại đây kể cả khi mở lại ứng dụng.',
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              const SectionHeader(title: 'Tiện ích trong tòa nhà'),
              const SizedBox(height: 10),
              if (facilities.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 32),
                  child: EmptyStateView(
                    icon: Icons.pool_outlined,
                    title: 'Chưa có tiện ích khả dụng',
                    subtitle:
                        'Các tiện ích chung của tòa nhà (phòng sinh hoạt, hồ bơi, BBQ...) sẽ xuất hiện tại đây.',
                  ),
                )
              else
                ...facilities.map(
                  (facility) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Card(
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
                                    color: colors.primarySoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.sports_tennis_rounded,
                                    color: colors.primary,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        facility.ten,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: colors.navy,
                                        ),
                                      ),
                                      Text(
                                        'Sức chứa tối đa: ${facility.sucChua} người',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: colors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (facility.moTa != null &&
                                facility.moTa!.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                facility.moTa!,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            const Divider(),
                            const SizedBox(height: 10),
                            if (facility.khungGio.isEmpty)
                              Text(
                                'Hiện chưa có khung giờ mở đặt sắp tới.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colors.textSecondary,
                                ),
                              )
                            else
                              Column(
                                children: facility.khungGio.map((slot) {
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.background,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                formatTimeRange(
                                                  slot.batDau,
                                                  slot.ketThuc,
                                                ),
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: colors.navy,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                slot.isAvailable
                                                    ? 'Còn trống ${slot.conTrong}/${slot.sucChua}'
                                                    : 'Đã hết chỗ (${slot.daDat}/${slot.sucChua})',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: slot.isAvailable
                                                      ? colors.success
                                                      : colors.danger,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton(
                                          onPressed: slot.isAvailable
                                              ? () => _showBookDialog(
                                                    context,
                                                    facility,
                                                    slot,
                                                  )
                                              : null,
                                          style: ElevatedButton.styleFrom(
                                            minimumSize: const Size(0, 38),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                            ),
                                          ),
                                          child: const Text('Đặt chỗ'),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ElevatorTab extends ConsumerWidget {
  const _ElevatorTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final elevatorsAsync = ref.watch(elevatorRegistrationsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(elevatorRegistrationsProvider);
        await ref.read(elevatorRegistrationsProvider.future);
      },
      child: elevatorsAsync.when(
        loading: () =>
            const LoadingView(message: 'Đang tải đăng ký thang máy...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(elevatorRegistrationsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 60),
                EmptyStateView(
                  icon: Icons.elevator_outlined,
                  title: 'Chưa có đăng ký thang máy',
                  subtitle:
                      'Đăng ký sử dụng thang máy chuyển đồ / nội thất để Ban quản lý bố trí hỗ trợ.',
                  action: ElevatedButton.icon(
                    onPressed: () => _showCreateElevatorSheet(context, ref),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Đăng ký thang máy'),
                  ),
                ),
              ],
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Ngày ${formatDate(item.ngayChuyen)}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: colors.navy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(code: item.trangThai),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (item.maCanHo != null)
                        InfoRow(label: 'Căn hộ', value: item.maCanHo!),
                      InfoRow(
                        label: 'Khung giờ',
                        value:
                            '${trimTimeSeconds(item.gioBatDau)} - ${trimTimeSeconds(item.gioKetThuc)}',
                      ),
                      if (item.ghiChu != null && item.ghiChu!.isNotEmpty)
                        InfoRow(label: 'Ghi chú', value: item.ghiChu!),
                      InfoRow(
                        label: 'Ngày gửi',
                        value: formatDateTime(item.taoLuc),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ServiceRegistrationsTab extends ConsumerWidget {
  const _ServiceRegistrationsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final servicesAsync = ref.watch(serviceRegistrationsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(serviceRegistrationsProvider);
        await ref.read(serviceRegistrationsProvider.future);
      },
      child: servicesAsync.when(
        loading: () =>
            const LoadingView(message: 'Đang tải đăng ký dịch vụ...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(serviceRegistrationsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 60),
                EmptyStateView(
                  icon: Icons.miscellaneous_services_outlined,
                  title: 'Chưa có yêu cầu dịch vụ nào',
                  subtitle:
                      'Đăng ký thẻ cư dân, gửi xe tháng, vệ sinh căn hộ hoặc các dịch vụ tiện ích khác.',
                  action: ElevatedButton.icon(
                    onPressed: () => _showCreateServiceSheet(context, ref),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Đăng ký dịch vụ'),
                  ),
                ),
              ],
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              item.tenDichVu,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: colors.navy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(code: item.trangThai),
                        ],
                      ),
                      if (item.moTa != null && item.moTa!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          item.moTa!,
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      const Divider(),
                      const SizedBox(height: 6),
                      if (item.maCanHo != null)
                        InfoRow(label: 'Căn hộ', value: item.maCanHo!),
                      InfoRow(
                        label: 'Ngày gửi',
                        value: formatDateTime(item.taoLuc),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

Future<void> _showCreateElevatorSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final apartments = await ref.read(apartmentsProvider.future).catchError((_) {
    return <ApartmentModel>[];
  });
  if (!context.mounted) return;
  if (apartments.isEmpty) {
    showAppSnackBar(
      context,
      'Bạn chưa có căn hộ nào được gắn để đăng ký thang máy.',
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
    builder: (_) => const _CreateElevatorSheet(),
  );
}

class _CreateElevatorSheet extends ConsumerStatefulWidget {
  const _CreateElevatorSheet();

  @override
  ConsumerState<_CreateElevatorSheet> createState() =>
      _CreateElevatorSheetState();
}

class _CreateElevatorSheetState extends ConsumerState<_CreateElevatorSheet> {
  final _noteController = TextEditingController();
  int? _apartmentId;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 11, minute: 0);
  bool _isSubmitting = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _submit() async {
    if (_apartmentId == null) return;
    if (_toMinutes(_endTime) <= _toMinutes(_startTime)) {
      showAppSnackBar(
        context,
        'Giờ kết thúc phải sau giờ bắt đầu.',
        isError: true,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref.read(serviceApiProvider).createElevatorRegistration(
            canHoId: _apartmentId!,
            ngayChuyen: formatIsoDate(_selectedDate),
            gioBatDau: formatTimeOfDay(_startTime),
            gioKetThuc: formatTimeOfDay(_endTime),
            ghiChu: _noteController.text.trim(),
          );
      ref.invalidate(elevatorRegistrationsProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppSnackBar(
        context,
        'Đã gửi đăng ký thang máy. Chờ Ban quản lý duyệt.',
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
    final colors = context.appColors;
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Đăng ký thang máy chuyển đồ',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: colors.navy,
              ),
            ),
            const SizedBox(height: 16),
            ApartmentDropdownField(
              apartments: apartments,
              selectedId: _apartmentId,
              labelText: 'Căn hộ',
              onChanged: _isSubmitting
                  ? null
                  : (val) => setState(() => _apartmentId = val),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: colors.border),
              ),
              leading: const Icon(Icons.calendar_today_outlined),
              title: const Text('Ngày chuyển', style: TextStyle(fontSize: 12)),
              subtitle: Text(
                formatDate(_selectedDate),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: colors.navy,
                ),
              ),
              onTap: _isSubmitting
                  ? null
                  : () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(now.year, now.month, now.day),
                        lastDate: now.add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setState(() => _selectedDate = picked);
                      }
                    },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: colors.border),
                    ),
                    title: const Text('Từ giờ', style: TextStyle(fontSize: 12)),
                    subtitle: Text(
                      formatTimeOfDay(_startTime),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: colors.navy,
                      ),
                    ),
                    onTap: _isSubmitting
                        ? null
                        : () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: _startTime,
                            );
                            if (picked != null) {
                              setState(() => _startTime = picked);
                            }
                          },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: colors.border),
                    ),
                    title:
                        const Text('Đến giờ', style: TextStyle(fontSize: 12)),
                    subtitle: Text(
                      formatTimeOfDay(_endTime),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: colors.navy,
                      ),
                    ),
                    onTap: _isSubmitting
                        ? null
                        : () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: _endTime,
                            );
                            if (picked != null) {
                              setState(() => _endTime = picked);
                            }
                          },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              enabled: !_isSubmitting,
              maxLines: 2,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Ghi chú (tùy chọn)',
                hintText: 'VD: Chuyển tủ lạnh và sofa lên tầng 10',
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
                    : const Text('Gửi đăng ký thang máy'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showCreateServiceSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final apartments = await ref.read(apartmentsProvider.future).catchError((_) {
    return <ApartmentModel>[];
  });
  if (!context.mounted) return;
  if (apartments.isEmpty) {
    showAppSnackBar(
      context,
      'Bạn chưa có căn hộ nào được gắn để đăng ký dịch vụ.',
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
    builder: (_) => const _CreateServiceSheet(),
  );
}

class _CreateServiceSheet extends ConsumerStatefulWidget {
  const _CreateServiceSheet();

  @override
  ConsumerState<_CreateServiceSheet> createState() =>
      _CreateServiceSheetState();
}

class _CreateServiceSheetState extends ConsumerState<_CreateServiceSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  int? _apartmentId;
  bool _isSubmitting = false;

  static const _suggestions = [
    'Gửi xe máy tháng',
    'Gửi ô tô tháng',
    'Cấp lại thẻ cư dân',
    'Vệ sinh căn hộ',
    'Bảo trì điều hòa',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _apartmentId == null) return;

    setState(() => _isSubmitting = true);
    try {
      await ref.read(serviceApiProvider).createServiceRegistration(
            canHoId: _apartmentId!,
            tenDichVu: _nameController.text.trim(),
            moTa: _descController.text.trim(),
          );
      ref.invalidate(serviceRegistrationsProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppSnackBar(
        context,
        'Đã gửi đăng ký dịch vụ thành công.',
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
    final colors = context.appColors;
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
              Text(
                'Đăng ký dịch vụ chung cư',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: colors.navy,
                ),
              ),
              const SizedBox(height: 16),
              ApartmentDropdownField(
                apartments: apartments,
                selectedId: _apartmentId,
                labelText: 'Căn hộ',
                onChanged: _isSubmitting
                    ? null
                    : (val) => setState(() => _apartmentId = val),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _suggestions
                    .map(
                      (s) => ActionChip(
                        label: Text(s, style: const TextStyle(fontSize: 12)),
                        onPressed: _isSubmitting
                            ? null
                            : () => _nameController.text = s,
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _nameController,
                enabled: !_isSubmitting,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Tên dịch vụ *',
                  hintText: 'Nhập tên dịch vụ cần đăng ký',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Vui lòng nhập tên dịch vụ';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descController,
                enabled: !_isSubmitting,
                maxLines: 3,
                maxLength: 3000,
                decoration: const InputDecoration(
                  labelText: 'Mô tả / Yêu cầu chi tiết (tùy chọn)',
                  hintText: 'VD: Biển số xe 59A1-12345, bắt đầu từ tháng sau',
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
                      : const Text('Gửi đăng ký dịch vụ'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
