import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tu_lojita_business/features/auth/presentation/providers/auth_providers.dart';
import 'package:tu_lojita_business/features/company_onboarding/presentation/providers/company_onboarding_providers.dart';
import '../../domain/entities/company_subscription.dart';
import '../../domain/entities/platform_payment_method.dart';

class CommissionBranchDebtItem {
  final String storeId;
  final String storeName;
  final String? branchName;
  final String? billingId;
  final String? billingStatus;
  final bool isSuspendedByCommissions;
  final double commissionDebt;
  final double fineAmount;
  final double totalDue;

  const CommissionBranchDebtItem({
    required this.storeId,
    required this.storeName,
    this.branchName,
    this.billingId,
    this.billingStatus,
    this.isSuspendedByCommissions = false,
    this.commissionDebt = 0.0,
    this.fineAmount = 0.0,
    this.totalDue = 0.0,
  });

  String get displayLabel =>
      (branchName != null && branchName!.trim().isNotEmpty)
          ? '$storeName (${branchName!.trim()})'
          : storeName;

  factory CommissionBranchDebtItem.fromJson(Map<String, dynamic> json) {
    return CommissionBranchDebtItem(
      storeId: json['storeId']?.toString() ?? '',
      storeName: json['storeName']?.toString() ?? 'Sucursal',
      branchName: json['branchName']?.toString(),
      billingId: json['billingId']?.toString(),
      billingStatus: json['billingStatus']?.toString(),
      isSuspendedByCommissions: json['isSuspendedByCommissions'] == true,
      commissionDebt:
          double.tryParse(json['commissionDebt']?.toString() ?? '0') ?? 0.0,
      fineAmount:
          double.tryParse(json['fineAmount']?.toString() ?? '0') ?? 0.0,
      totalDue: double.tryParse(json['totalDue']?.toString() ?? '0') ?? 0.0,
    );
  }
}

class SubscriptionPaymentBreakdown {
  final double membershipBaseFee;
  final double membershipLateFee;
  final double membershipTotalDue;
  final List<CommissionBranchDebtItem> commissionBranches;
  final double combinedTotalDue;

  const SubscriptionPaymentBreakdown({
    this.membershipBaseFee = 20.0,
    this.membershipLateFee = 0.0,
    this.membershipTotalDue = 20.0,
    this.commissionBranches = const [],
    this.combinedTotalDue = 20.0,
  });

  factory SubscriptionPaymentBreakdown.fromJson(Map<String, dynamic> json) {
    final branchesRaw = json['commissionBranches'] as List? ?? const [];
    return SubscriptionPaymentBreakdown(
      membershipBaseFee:
          double.tryParse(json['membershipBaseFee']?.toString() ?? '20') ??
              20.0,
      membershipLateFee:
          double.tryParse(json['membershipLateFee']?.toString() ?? '0') ?? 0.0,
      membershipTotalDue:
          double.tryParse(json['membershipTotalDue']?.toString() ?? '20') ??
              20.0,
      commissionBranches: branchesRaw
          .whereType<Map>()
          .map((e) =>
              CommissionBranchDebtItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      combinedTotalDue:
          double.tryParse(json['combinedTotalDue']?.toString() ?? '20') ?? 20.0,
    );
  }
}

class PendingAllocationItem {
  final String storeId;
  final String storeName;
  final String? branchName;
  final double amount;

  const PendingAllocationItem({
    required this.storeId,
    required this.storeName,
    this.branchName,
    required this.amount,
  });

  String get displayLabel =>
      (branchName != null && branchName!.trim().isNotEmpty)
          ? '$storeName (${branchName!.trim()})'
          : storeName;

  factory PendingAllocationItem.fromJson(Map<String, dynamic> json) {
    return PendingAllocationItem(
      storeId: json['storeId']?.toString() ?? '',
      storeName: json['storeName']?.toString() ?? 'Sucursal',
      branchName: json['branchName']?.toString(),
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0,
    );
  }
}

class PendingPaymentBreakdown {
  final double totalAmount;
  final double subscriptionAmount;
  final List<PendingAllocationItem> commissionAllocations;

  const PendingPaymentBreakdown({
    required this.totalAmount,
    required this.subscriptionAmount,
    this.commissionAllocations = const [],
  });

  factory PendingPaymentBreakdown.fromJson(Map<String, dynamic> json) {
    final list = json['commissionAllocations'] as List? ?? const [];
    return PendingPaymentBreakdown(
      totalAmount:
          double.tryParse(json['totalAmount']?.toString() ?? '0') ?? 0.0,
      subscriptionAmount:
          double.tryParse(json['subscriptionAmount']?.toString() ?? '0') ?? 0.0,
      commissionAllocations: list
          .whereType<Map>()
          .map((e) =>
              PendingAllocationItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class SubscriptionState {
  final bool isLoading;
  final String? errorMessage;
  final CompanySubscription? subscription;
  final List<PlatformPaymentMethod> paymentMethods;
  final bool isReportingPayment;
  final bool isPaymentRejected;
  final String? lastRejectionReason;
  final SubscriptionPaymentBreakdown? paymentBreakdown;
  final PendingPaymentBreakdown? pendingPaymentBreakdown;

  const SubscriptionState({
    this.isLoading = false,
    this.errorMessage,
    this.subscription,
    this.paymentMethods = const [],
    this.isReportingPayment = false,
    this.isPaymentRejected = false,
    this.lastRejectionReason,
    this.paymentBreakdown,
    this.pendingPaymentBreakdown,
  });

  SubscriptionState copyWith({
    bool? isLoading,
    String? errorMessage,
    CompanySubscription? subscription,
    List<PlatformPaymentMethod>? paymentMethods,
    bool? isReportingPayment,
    bool? isPaymentRejected,
    String? lastRejectionReason,
    SubscriptionPaymentBreakdown? paymentBreakdown,
    PendingPaymentBreakdown? pendingPaymentBreakdown,
    bool clearPendingBreakdown = false,
  }) {
    return SubscriptionState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      subscription: subscription ?? this.subscription,
      paymentMethods: paymentMethods ?? this.paymentMethods,
      isReportingPayment: isReportingPayment ?? this.isReportingPayment,
      isPaymentRejected: isPaymentRejected ?? this.isPaymentRejected,
      lastRejectionReason: lastRejectionReason ?? this.lastRejectionReason,
      paymentBreakdown: paymentBreakdown ?? this.paymentBreakdown,
      pendingPaymentBreakdown: clearPendingBreakdown
          ? null
          : (pendingPaymentBreakdown ?? this.pendingPaymentBreakdown),
    );
  }
}

final subscriptionProvider =
    NotifierProvider<SubscriptionNotifier, SubscriptionState>(
  () => SubscriptionNotifier(),
);

class SubscriptionNotifier extends Notifier<SubscriptionState> {
  @override
  SubscriptionState build() {
    return const SubscriptionState();
  }

  Dio get _dio => ref.read(dioProvider);

  Future<void> loadPaymentMethods() async {
    try {
      final methodsRes = await _dio.get('/platform-payment-methods');
      final methodsList = (methodsRes.data as List)
          .map((m) => PlatformPaymentMethod.fromJson(m))
          .toList();
      state = state.copyWith(paymentMethods: methodsList);
    } catch (_) {}
  }

  Future<void> loadSubscriptionAndMethods() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await loadPaymentMethods();

      final subRes = await _dio.get('/subscriptions/my-subscription');
      final subData = subRes.data['subscription'] as Map<String, dynamic>;
      final subscription = CompanySubscription.fromJson(subData);
      final isPaymentRejected =
          subRes.data['isPaymentRejected'] as bool? ?? false;
      final lastRejectionReason =
          subRes.data['lastRejectionReason'] as String?;
      final breakdownJson = subRes.data['paymentBreakdown'];
      final pendingJson = subRes.data['pendingPaymentBreakdown'];

      state = state.copyWith(
        isLoading: false,
        subscription: subscription,
        isPaymentRejected: isPaymentRejected,
        lastRejectionReason: lastRejectionReason,
        paymentBreakdown: breakdownJson is Map
            ? SubscriptionPaymentBreakdown.fromJson(
                Map<String, dynamic>.from(breakdownJson),
              )
            : null,
        pendingPaymentBreakdown: pendingJson is Map
            ? PendingPaymentBreakdown.fromJson(
                Map<String, dynamic>.from(pendingJson),
              )
            : null,
        clearPendingBreakdown: pendingJson == null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error al consultar información de suscripción',
      );
    }
  }

  Future<bool> reportSubscriptionPayment({
    required double amount,
    required String paymentMethodId,
    required String referenceNumber,
    required File receiptFile,
    List<String> selectedCommissionStoreIds = const [],
  }) async {
    state = state.copyWith(
      isReportingPayment: true,
      errorMessage: null,
      isPaymentRejected: false,
    );
    final imageDataSource = ref.read(imageRemoteDataSourceProvider);
    String? uploadedReceiptUrl;
    try {
      uploadedReceiptUrl = await imageDataSource.uploadImage(receiptFile);

      await _dio.post(
        '/subscriptions/report-payment',
        data: {
          'amount': amount,
          'paymentMethodId': paymentMethodId,
          'referenceNumber': referenceNumber,
          'receiptImageUrl': uploadedReceiptUrl,
          if (selectedCommissionStoreIds.isNotEmpty)
            'selectedCommissionStoreIds': selectedCommissionStoreIds,
        },
      );

      await loadSubscriptionAndMethods();
      state = state.copyWith(isReportingPayment: false);
      return true;
    } on DioException catch (e) {
      if (uploadedReceiptUrl != null && uploadedReceiptUrl.isNotEmpty) {
        await imageDataSource.deleteImage(uploadedReceiptUrl);
      }
      final msg = e.response?.data is Map
          ? e.response?.data['message']?.toString()
          : null;
      state = state.copyWith(
        isReportingPayment: false,
        errorMessage: msg ?? 'Error al enviar comprobante de pago',
      );
      return false;
    } catch (e) {
      if (uploadedReceiptUrl != null && uploadedReceiptUrl.isNotEmpty) {
        await imageDataSource.deleteImage(uploadedReceiptUrl);
      }
      state = state.copyWith(
        isReportingPayment: false,
        errorMessage: 'Error al enviar comprobante de pago',
      );
      return false;
    }
  }
}
