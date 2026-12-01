import 'package:flutter_test/flutter_test.dart';
import 'package:tu_lojita_business/features/dashboard/domain/entities/store.dart';
import 'package:tu_lojita_business/features/subscription/presentation/providers/subscription_provider.dart';

void main() {
  group('Store scheduled deletion pause & SubscriptionPaymentBreakdown', () {
    test('remainingGraceDays stays frozen when deletionPausedAt is set', () {
      final now = DateTime.now();
      final scheduled = now.add(const Duration(days: 4, hours: 12));
      final pausedAt = now.subtract(const Duration(days: 2));

      final store = Store(
        id: 'st-1',
        name: 'Mi Tienda',
        logo: '',
        status: 'INACTIVE',
        deletionScheduledAt: scheduled,
        deletionPausedAt: pausedAt,
      );

      expect(store.isScheduledForDeletion, isTrue);
      expect(store.isDeletionPaused, isTrue);
      // Diff between (now + 4d12h) and (now - 2d) is 6d12h => 6 + 1 = 7 days frozen
      expect(store.remainingGraceDays, 7);
    });

    test('SubscriptionPaymentBreakdown parses membership + late fee + branches', () {
      final breakdown = SubscriptionPaymentBreakdown.fromJson({
        'membershipBaseFee': 20,
        'membershipLateFee': 5,
        'membershipTotalDue': 25,
        'combinedTotalDue': 39.5,
        'commissionBranches': [
          {
            'storeId': 'st-a',
            'storeName': 'Tienda A',
            'branchName': 'Centro',
            'billingId': 'bill-a',
            'billingStatus': 'SUSPENDED',
            'isSuspendedByCommissions': true,
            'commissionDebt': 12.5,
            'fineAmount': 2.0,
            'totalDue': 14.5,
          },
        ],
      });

      expect(breakdown.membershipTotalDue, 25.0);
      expect(breakdown.combinedTotalDue, 39.5);
      expect(breakdown.commissionBranches.length, 1);
      expect(breakdown.commissionBranches.first.displayLabel, 'Tienda A (Centro)');
      expect(breakdown.commissionBranches.first.isSuspendedByCommissions, isTrue);
    });
  });
}
