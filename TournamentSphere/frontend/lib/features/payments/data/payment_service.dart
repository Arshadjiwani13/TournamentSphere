import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors.dart';
import '../../registration/data/registration_repository.dart';

class PaymentOrder extends Equatable {
  const PaymentOrder({required this.orderId, required this.amountPaise, required this.description, required this.mode, this.keyId, this.payBy});
  final String orderId;
  final int amountPaise;
  final String description;
  final String mode; // mock | live
  final String? keyId;
  final DateTime? payBy;

  bool get isMock => mode == 'mock';

  factory PaymentOrder.fromJson(Map<String, dynamic> j) => PaymentOrder(
        orderId: j['order_id'] as String,
        amountPaise: (j['amount_paise'] as num).toInt(),
        description: (j['description'] as String?) ?? 'Tournament entry',
        mode: (j['mode'] as String?) ?? 'live',
        keyId: j['key_id'] as String?,
        payBy: j['pay_by'] == null ? null : DateTime.parse(j['pay_by'] as String).toLocal(),
      );

  @override
  List<Object?> get props => [orderId, amountPaise, description, mode, keyId, payBy];
}

abstract class PaymentService {
  /// Server sets the amount from the event fee; reuses an open order on retry.
  Future<PaymentOrder> createOrder(String entryId);

  /// Development only (PAYMENTS_MODE=mock): simulates the customer paying.
  Future<void> completeMockPayment(String orderId, {required bool success});

  /// Waits until the payment webhook has confirmed the entry.
  Future<bool> awaitConfirmation(String entryId, {Duration timeout});
}

class SupabasePaymentService implements PaymentService {
  SupabasePaymentService(this._client, this._registrations);
  final SupabaseClient _client;
  final RegistrationRepository _registrations;

  @override
  Future<PaymentOrder> createOrder(String entryId) async {
    final res = await _client.functions.invoke('create-payment-order', body: {'entry_id': entryId});
    return PaymentOrder.fromJson(res.data as Map<String, dynamic>);
  }

  @override
  Future<void> completeMockPayment(String orderId, {required bool success}) async {
    final res = await _client.functions.invoke('mock-payment-complete',
        body: {'order_id': orderId, 'outcome': success ? 'success' : 'failure'});
    final data = res.data;
    if (data is Map && data['status'] == 'processed' && data['result'] == 'amount_mismatch') {
      throw const AppException('The payment amount did not match. Nothing was confirmed.');
    }
  }

  @override
  Future<bool> awaitConfirmation(String entryId, {Duration timeout = const Duration(seconds: 20)}) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      final entries = await _registrations.myEntries();
      final e = entries.where((x) => x.entryId == entryId).firstOrNull;
      if (e != null && e.status == 'confirmed') return true;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    return false;
  }
}
