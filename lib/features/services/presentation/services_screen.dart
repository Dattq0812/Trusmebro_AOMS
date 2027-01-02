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
          label: const Text('Yêu cầu tự do'),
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
          _ServicesHubTab(),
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
    FacilitySlotModel slot, {
    required int alreadyBooked,
  }) async {
    final allApartments = await ref
        .read(apartmentsProvider.future)
        .catchError((_) => <ApartmentModel>[]);
    if (!context.mounted) return;
    final matchingApartments = allApartments
        .where((a) => a.toaNhaId == facility.toaNhaId)
        .toList();

    int quantity = 1;
    int? selectedApartmentId =
        matchingApartments.isNotEmpty ? matchingApartments.first.id : null;
    bool isSubmitting = false;
    final maxAllowed = slot.remainingPersonalQuota(alreadyBooked);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final colors = context.appColors;
            return AlertDialog(
              title: Text('Đặt ${facility.ten}'),
              content: SingleChildScrollView(
                child: Column(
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
                      'Còn trống: ${slot.conTrong}/${slot.sucChua} chỗ'
                      '${slot.gioiHanMoiNguoi != null ? ' • Giới hạn ${slot.gioiHanMoiNguoi}/cư dân' : ''}',
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.textSecondary,
                      ),
                    ),
                    if (alreadyBooked > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        slot.gioiHanMoiNguoi != null
                            ? 'Bạn đã đặt $alreadyBooked/${slot.gioiHanMoiNguoi} suất (còn được đặt thêm tối đa $maxAllowed).'
                            : 'Bạn đã đặt $alreadyBooked suất trong khung giờ này.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: maxAllowed > 0 ? colors.info : colors.danger,
                        ),
                      ),
                    ],
                    if (matchingApartments.length > 1) ...[
                      const SizedBox(height: 14),
                      ApartmentDropdownField(
                        apartments: matchingApartments,
                        selectedId: selectedApartmentId,
                        labelText: 'Căn hộ sử dụng tiện ích',
                        onChanged: isSubmitting
                            ? null
                            : (val) =>
                                setDialogState(() => selectedApartmentId = val),
                      ),
                    ] else if (matchingApartments.length == 1) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Căn hộ: ${matchingApartments.first.maCanHo}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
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
                                  (!isSubmitting && quantity < maxAllowed)
                                      ? () =>
                                          setDialogState(() => quantity += 1)
                                      : null,
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting || maxAllowed < 1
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
                                  canHoId: selectedApartmentId,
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
    final bookingsState = ref.watch(myFacilityBookingsProvider);
    final allBookings = bookingsState.bookings;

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
              if (bookingsState.syncError != null) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.warningSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 18,
                        color: colors.warning,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${bookingsState.syncError} Dữ liệu lưu tạm có thể đã cũ.',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.warning,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => ref
                            .read(myFacilityBookingsProvider.notifier)
                            .refresh(),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              ],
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
                                      [
                                        'SL: ${b.soLuong} chỗ',
                                        if (b.maCanHo != null &&
                                            b.maCanHo!.isNotEmpty)
                                          'Căn ${b.maCanHo}',
                                        if (b.taoLuc != null)
                                          formatDateTime(b.taoLuc),
                                      ].join(' • '),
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
                        'Chưa có lượt đặt tiện ích nào. Chọn khung giờ bên dưới để đặt chỗ.',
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
                                  final userBooked = bookingsState
                                      .activeBookedQuantityForSlot(slot.id);
                                  final remainingQuota = slot
                                      .remainingPersonalQuota(userBooked);
                                  final canBook =
                                      slot.isAvailable && remainingQuota > 0;
                                  final quotaReached =
                                      slot.isAvailable && remainingQuota == 0;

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
                                                !slot.isAvailable
                                                    ? 'Đã hết chỗ (${slot.daDat}/${slot.sucChua})'
                                                    : quotaReached
                                                        ? 'Đã đạt giới hạn của bạn ($userBooked/${slot.gioiHanMoiNguoi} suất)'
                                                        : 'Còn trống ${slot.conTrong}/${slot.sucChua}'
                                                            '${slot.gioiHanMoiNguoi != null ? ' • Tối đa ${slot.gioiHanMoiNguoi}/người' : ''}'
                                                            '${userBooked > 0 ? ' (đã đặt $userBooked)' : ''}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: canBook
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
                                          onPressed: canBook
                                              ? () => _showBookDialog(
                                                    context,
                                                    facility,
                                                    slot,
                                                    alreadyBooked: userBooked,
                                                  )
                                              : null,
                                          style: ElevatedButton.styleFrom(
                                            minimumSize: const Size(0, 38),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                            ),
                                          ),
                                          child: Text(
                                            quotaReached
                                                ? 'Đã đủ suất'
                                                : 'Đặt chỗ',
                                          ),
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

/// Phase 7 upgraded Services tab combining:
/// 0) Catalog & Slot Booking (`/api/dich-vu`, `/api/dich-vu/:id/khung-gio`, `/api/dat-dich-vu`)
/// 1) Free-form Service Requests (`/api/dang-ky-dich-vu`)
class _ServicesHubTab extends ConsumerStatefulWidget {
  const _ServicesHubTab();

  @override
  ConsumerState<_ServicesHubTab> createState() => _ServicesHubTabState();
}

class _ServicesHubTabState extends ConsumerState<_ServicesHubTab> {
  int _section = 0; // 0 = Catalog & Slot Bookings, 1 = Free-form Requests

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment<int>(
                  value: 0,
                  icon: Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text('Đặt lịch (Catalog)'),
                ),
                ButtonSegment<int>(
                  value: 1,
                  icon: Icon(Icons.edit_note_rounded, size: 18),
                  label: Text('Yêu cầu tự do'),
                ),
              ],
              selected: {_section},
              onSelectionChanged: (sel) => setState(() => _section = sel.first),
            ),
          ),
        ),
        Expanded(
          child: _section == 0
              ? const _CatalogServicesSection()
              : const _FreeformServiceRequestsSection(),
        ),
      ],
    );
  }
}

class _CatalogServicesSection extends ConsumerStatefulWidget {
  const _CatalogServicesSection();

  @override
  ConsumerState<_CatalogServicesSection> createState() =>
      _CatalogServicesSectionState();
}

class _CatalogServicesSectionState
    extends ConsumerState<_CatalogServicesSection> {
  String _bookingFilter = 'ALL';

  Future<void> _confirmCancelServiceBooking(int bookingId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hủy lượt đặt dịch vụ'),
        content: Text('Bạn có chắc muốn hủy lượt đặt dịch vụ #$bookingId?'),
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

    try {
      await ref.read(serviceApiProvider).cancelServiceBooking(bookingId);
      ref.invalidate(myServiceBookingsProvider);
      if (mounted) {
        showAppSnackBar(
          context,
          'Đã hủy lượt đặt dịch vụ #$bookingId.',
          isSuccess: true,
        );
      }
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.displayMessage, isError: true);
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString(), isError: true);
    }
  }

  Future<void> _openBookCatalogServiceSheet(CatalogServiceModel service) async {
    final apartments = await ref.read(apartmentsProvider.future).catchError((_) {
      return <ApartmentModel>[];
    });
    if (!mounted) return;
    if (apartments.isEmpty) {
      showAppSnackBar(
        context,
        'Bạn chưa có căn hộ nào được gắn để đặt dịch vụ.',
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
      builder: (_) => _BookCatalogServiceSheet(service: service),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final catalogAsync = ref.watch(catalogServicesProvider);
    final bookingsAsync = ref.watch(myServiceBookingsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(catalogServicesProvider);
        ref.invalidate(myServiceBookingsProvider);
        await Future.wait([
          ref
              .read(catalogServicesProvider.future)
              .catchError((_) => <CatalogServiceModel>[]),
          ref
              .read(myServiceBookingsProvider.future)
              .catchError((_) => <ServiceBookingModel>[]),
        ]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 96),
        children: [
          bookingsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (allBookings) {
              if (allBookings.isEmpty) return const SizedBox.shrink();
              final filtered = switch (_bookingFilter) {
                'UPCOMING' => allBookings.where((b) => b.isUpcoming).toList(),
                'CANCELLED' => allBookings.where((b) => b.isCancelled).toList(),
                _ => allBookings,
              };

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Lịch đặt dịch vụ của tôi (${allBookings.length})',
                  ),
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
                  if (filtered.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          'Không có lượt đặt dịch vụ nào trong bộ lọc này.',
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else
                    ...filtered.map(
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
                                        '${b.tenDichVu ?? 'Dịch vụ'}${b.maDichVu != null ? ' (${b.maDichVu})' : ''}',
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
                                const SizedBox(height: 4),
                                Text(
                                  formatTimeRange(b.batDau, b.ketThuc),
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        [
                                          if (b.maCanHo != null)
                                            'Căn ${b.maCanHo}',
                                          'SL: ${b.soLuong}',
                                          b.thanhTien > 0
                                              ? formatCurrency(b.thanhTien)
                                              : 'Miễn phí',
                                        ].join(' • '),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: colors.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (b.canCancel)
                                      TextButton(
                                        onPressed: () =>
                                            _confirmCancelServiceBooking(b.id),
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
                  const SizedBox(height: 16),
                ],
              );
            },
          ),
          const SectionHeader(title: 'Danh mục dịch vụ theo khung giờ'),
          const SizedBox(height: 10),
          catalogAsync.when(
            loading: () =>
                const LoadingView(message: 'Đang tải danh mục dịch vụ...'),
            error: (error, _) => ErrorStateView(
              error: error,
              onRetry: () => ref.invalidate(catalogServicesProvider),
            ),
            data: (services) {
              if (services.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.only(top: 32),
                  child: EmptyStateView(
                    icon: Icons.storefront_outlined,
                    title: 'Chưa có dịch vụ catalog khả dụng',
                    subtitle:
                        'Khi Ban quản lý mở danh mục dịch vụ đặt lịch cho tòa nhà, bạn có thể chọn khung giờ tại đây.',
                  ),
                );
              }

              return Column(
                children: services
                    .map(
                      (service) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            service.ten,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                              color: colors.navy,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            [
                                              service.maDichVu,
                                              if (service.nhom != null &&
                                                  service.nhom!.isNotEmpty)
                                                service.nhom!,
                                              '${service.thoiLuongPhut} phút',
                                            ].join(' • '),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: colors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      service.isFree
                                          ? 'Miễn phí'
                                          : formatCurrency(service.donGia),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: colors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                if (service.moTa != null &&
                                    service.moTa!.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    service.moTa!,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        _openBookCatalogServiceSheet(service),
                                    icon: const Icon(
                                      Icons.schedule_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Chọn khung giờ & Đặt'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BookCatalogServiceSheet extends ConsumerStatefulWidget {
  final CatalogServiceModel service;

  const _BookCatalogServiceSheet({required this.service});

  @override
  ConsumerState<_BookCatalogServiceSheet> createState() =>
      _BookCatalogServiceSheetState();
}

class _BookCatalogServiceSheetState
    extends ConsumerState<_BookCatalogServiceSheet> {
  int? _apartmentId;
  int? _selectedSlotId;
  int _quantity = 1;
  bool _isSubmitting = false;

  Future<void> _submit(ServiceSlotModel slot) async {
    if (_apartmentId == null) return;
    setState(() => _isSubmitting = true);
    try {
      await ref.read(serviceApiProvider).bookCatalogService(
            serviceId: widget.service.id,
            khungGioId: slot.id,
            canHoId: _apartmentId,
            soLuong: _quantity,
          );
      ref.invalidate(serviceSlotsProvider(widget.service.id));
      ref.invalidate(myServiceBookingsProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppSnackBar(
        context,
        'Đã đặt lịch "${widget.service.ten}" thành công.',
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
    final buildingApts = apartments
        .where((a) => a.toaNhaId == widget.service.toaNhaId)
        .toList();
    final selectableApts =
        buildingApts.isNotEmpty ? buildingApts : apartments;
    if (selectableApts.isNotEmpty &&
        (_apartmentId == null ||
            !selectableApts.any((a) => a.id == _apartmentId))) {
      _apartmentId = selectableApts.first.id;
    }

    final slotsAsync = ref.watch(serviceSlotsProvider(widget.service.id));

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
              'Đặt ${widget.service.ten}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: colors.navy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.service.isFree ? 'Miễn phí' : formatCurrency(widget.service.donGia)} • ${widget.service.thoiLuongPhut} phút',
              style: TextStyle(fontSize: 13, color: colors.textSecondary),
            ),
            const SizedBox(height: 14),
            ApartmentDropdownField(
              apartments: selectableApts,
              selectedId: _apartmentId,
              labelText: 'Căn hộ sử dụng dịch vụ',
              onChanged: _isSubmitting
                  ? null
                  : (val) => setState(() => _apartmentId = val),
            ),
            const SizedBox(height: 14),
            Text(
              'Chọn khung giờ khả dụng',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: colors.navy,
              ),
            ),
            const SizedBox(height: 8),
            slotsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Text(
                'Không tải được khung giờ: $error',
                style: TextStyle(color: colors.danger),
              ),
              data: (slots) {
                if (slots.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Hiện chưa có khung giờ mở đặt cho dịch vụ này.',
                      style: TextStyle(color: colors.textSecondary),
                    ),
                  );
                }

                final myBookings =
                    ref.watch(myServiceBookingsProvider).value ?? [];
                int bookedForSlot(int slotId) => myBookings
                    .where(
                      (b) => b.khungGioId == slotId && b.trangThai == 'DA_DAT',
                    )
                    .fold<int>(0, (sum, b) => sum + b.soLuong);

                ServiceSlotModel? activeSlot;
                for (final s in slots) {
                  if (s.id == _selectedSlotId &&
                      s.remainingPersonalQuota(bookedForSlot(s.id)) > 0) {
                    activeSlot = s;
                    break;
                  }
                }
                if (activeSlot == null) {
                  for (final s in slots) {
                    if (s.remainingPersonalQuota(bookedForSlot(s.id)) > 0) {
                      activeSlot = s;
                      _selectedSlotId = s.id;
                      break;
                    }
                  }
                }

                final maxQty = activeSlot != null
                    ? activeSlot.remainingPersonalQuota(
                        bookedForSlot(activeSlot.id),
                      )
                    : 0;
                if (_quantity > maxQty && maxQty > 0) {
                  _quantity = maxQty;
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...slots.map((slot) {
                      final selected = slot.id == activeSlot?.id;
                      final userBooked = bookedForSlot(slot.id);
                      final cap = slot.remainingPersonalQuota(userBooked);
                      final canPick = slot.isAvailable && cap > 0;
                      final quotaReached = slot.isAvailable && cap == 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: (!canPick || _isSubmitting)
                              ? null
                              : () {
                                  setState(() {
                                    _selectedSlotId = slot.id;
                                    if (_quantity > cap) _quantity = cap;
                                    if (_quantity < 1) _quantity = 1;
                                  });
                                },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: selected
                                  ? colors.primarySoft
                                  : colors.background,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color:
                                    selected ? colors.primary : colors.border,
                                width: selected ? 1.5 : 1,
                              ),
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
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: colors.navy,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        !slot.isAvailable
                                            ? 'Đã hết chỗ'
                                            : quotaReached
                                                ? 'Đã đạt giới hạn ($userBooked/${slot.gioiHanMoiNguoi} suất)'
                                                : 'Còn ${slot.conTrong}/${slot.sucChua}'
                                                    '${slot.gioiHanMoiNguoi != null ? ' • Tối đa ${slot.gioiHanMoiNguoi}/người' : ''}'
                                                    '${userBooked > 0 ? ' (đã đặt $userBooked)' : ''}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: canPick
                                              ? colors.success
                                              : colors.danger,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  selected
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  color: selected
                                      ? colors.primary
                                      : colors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    if (activeSlot != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Số lượng',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: (!_isSubmitting && _quantity > 1)
                                    ? () => setState(() => _quantity -= 1)
                                    : null,
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text(
                                '$_quantity',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              IconButton(
                                onPressed:
                                    (!_isSubmitting && _quantity < maxQty)
                                        ? () => setState(() => _quantity += 1)
                                        : null,
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (!widget.service.isFree)
                        InfoRow(
                          label: 'Tổng tạm tính',
                          value:
                              formatCurrency(widget.service.donGia * _quantity),
                          valueStyle: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: colors.primary,
                          ),
                        ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSubmitting
                              ? null
                              : () => _submit(activeSlot!),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Xác nhận đặt dịch vụ'),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _FreeformServiceRequestsSection extends ConsumerWidget {
  const _FreeformServiceRequestsSection();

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
            const LoadingView(message: 'Đang tải yêu cầu dịch vụ...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(serviceRegistrationsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 50),
                EmptyStateView(
                  icon: Icons.miscellaneous_services_outlined,
                  title: 'Chưa có yêu cầu dịch vụ tự do nào',
                  subtitle:
                      'Gửi yêu cầu thẻ cư dân, gửi xe tháng hoặc hỗ trợ riêng ngoài danh mục đặt lịch.',
                  action: ElevatedButton.icon(
                    onPressed: () => _showCreateServiceSheet(context, ref),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Tạo yêu cầu dịch vụ'),
                  ),
                ),
              ],
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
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
        'Đã gửi yêu cầu dịch vụ thành công.',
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
                'Tạo yêu cầu dịch vụ tự do',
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
                      : const Text('Gửi yêu cầu dịch vụ'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
