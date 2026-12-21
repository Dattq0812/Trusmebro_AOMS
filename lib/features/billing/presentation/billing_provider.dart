import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/network/providers.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/billing/data/billing_api.dart';
import 'package:flutter_apt/features/billing/domain/billing_models.dart';
import 'package:flutter_apt/features/payment/data/payment_api.dart';
import 'package:flutter_apt/features/payment/domain/payment_model.dart';

final billingApiProvider = Provider<BillingApi>((ref) {
  return BillingApi(ref.watch(apiClientProvider));
});

final paymentApiProvider = Provider<PaymentApi>((ref) {
  return PaymentApi(ref.watch(apiClientProvider));
});

class BillingMonthFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setMonth(String? month) => state = month;
}

final billingMonthFilterProvider =
    NotifierProvider<BillingMonthFilterNotifier, String?>(
  BillingMonthFilterNotifier.new,
);

class BillingStatusFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setStatus(String? status) => state = status;
}

final billingStatusFilterProvider =
    NotifierProvider<BillingStatusFilterNotifier, String?>(
  BillingStatusFilterNotifier.new,
);

final invoicesProvider = FutureProvider<List<InvoiceModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  final month = ref.watch(billingMonthFilterProvider);
  return ref.watch(billingApiProvider).getInvoices(thang: month);
});

final allInvoicesProvider = FutureProvider<List<InvoiceModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(billingApiProvider).getInvoices();
});

final invoiceDetailProvider =
    FutureProvider.family<InvoiceModel, int>((ref, id) async {
  ref.watch(authProvider.select((s) => s.user?.id));
  return ref.watch(billingApiProvider).getInvoiceDetail(id);
});

final debtsProvider = FutureProvider<List<InvoiceModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(billingApiProvider).getDebts();
});

final receiptProvider =
    FutureProvider.family<ReceiptModel, int>((ref, invoiceId) async {
  ref.watch(authProvider.select((s) => s.user?.id));
  return ref.watch(billingApiProvider).getReceipt(invoiceId);
});

final paymentsProvider = FutureProvider<List<PaymentModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(paymentApiProvider).getPayments();
});
