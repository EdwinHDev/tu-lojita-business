import 'package:flutter/material.dart';
import 'package:tu_lojita_business/core/theme/app_theme.dart';
import 'package:tu_lojita_business/features/subscription/presentation/widgets/commission_guides_catalog.dart';

/// Fase operativa actual dentro del ciclo semanal de comisiones (VET).
enum CommissionCyclePhase {
  settled,
  accumulating,
  paymentWindowOpen,
  closingToday,
  inReview,
  suspended,
}

/// Tarjeta interactiva que visualiza los 4 hitos del ciclo semanal de pago
/// (`Jue–Dom` → `Lun 00:00` → `Mié -6h` → `Mié 11:59 PM VET`) sin lenguaje alarmista.
class CommissionCycleTimelineCard extends StatelessWidget {
  final CommissionCyclePhase phase;
  final int bufferHours;
  final String? fineRuleSummary;

  const CommissionCycleTimelineCard({
    super.key,
    required this.phase,
    required this.bufferHours,
    this.fineRuleSummary,
  });

  int get _activeStepIndex {
    switch (phase) {
      case CommissionCyclePhase.settled:
        return -1;
      case CommissionCyclePhase.accumulating:
        return 0;
      case CommissionCyclePhase.paymentWindowOpen:
        return 1;
      case CommissionCyclePhase.closingToday:
      case CommissionCyclePhase.inReview:
        return 2;
      case CommissionCyclePhase.suspended:
        return 3;
    }
  }

  @override
  Widget build(BuildContext context) {
    final safeBuffer = bufferHours < 0 ? 0 : bufferHours;
    final recHours = CommissionGuidesCatalog.recommendedAdvanceHours(safeBuffer);
    final activeIdx = _activeStepIndex;

    final steps = [
      _TimelineStepData(
        badge: 'Jue–Dom',
        title: 'Acumulas',
        subtitle: 'Sin cobros',
        icon: Icons.trending_up_rounded,
        onTap: () =>
            CommissionGuidesCatalog.showAccumulationVsCollection(context),
      ),
      _TimelineStepData(
        badge: 'Lun 00:00',
        title: 'Abre pago',
        subtitle: 'Lun–Mié',
        icon: Icons.lock_open_rounded,
        onTap: () => CommissionGuidesCatalog.showWeeklyCycleOverview(
          context,
          bufferHours: safeBuffer,
        ),
      ),
      _TimelineStepData(
        badge: 'Mié −${recHours}h',
        title: 'Pago ideal',
        subtitle: 'Confirmación',
        icon: Icons.verified_outlined,
        onTap: () => CommissionGuidesCatalog.showVerificationBuffer(
          context,
          bufferHours: safeBuffer,
        ),
      ),
      _TimelineStepData(
        badge: 'Mié 11:59p',
        title: 'Cierre VET',
        subtitle: 'Multa/pausa',
        icon: Icons.event_busy_outlined,
        onTap: () => CommissionGuidesCatalog.showGraceAndSuspension(
          context,
          fineRuleSummary: fineRuleSummary,
        ),
      ),
    ];

    final footerText = safeBuffer > 0
        ? 'Te sugerimos pagar al menos $recHours horas antes del miércoles 11:59 PM VET (margen mínimo de confirmación: $safeBuffer h).'
        : 'Te sugerimos pagar al menos $recHours horas antes del miércoles 11:59 PM VET para confirmar tu comprobante a tiempo.';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TuLojitaBrandColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TuLojitaBrandColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.timeline_rounded,
                size: 16,
                color: TuLojitaBrandColors.indigo600,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Cómo va tu ciclo esta semana',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: TuLojitaBrandColors.inkPrimary,
                  ),
                ),
              ),
              InkWell(
                onTap: () => CommissionGuidesCatalog.showWeeklyCycleOverview(
                  context,
                  bufferHours: safeBuffer,
                ),
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    'Toca un paso',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: TuLojitaBrandColors.indigo600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(steps.length, (i) {
              final step = steps[i];
              final isCurrent = activeIdx == i;
              final isCompleted = activeIdx > i;
              final isCutoffAlert =
                  isCurrent && phase == CommissionCyclePhase.suspended;
              final isClosingWarn =
                  isCurrent && phase == CommissionCyclePhase.closingToday;

              final Color accentColor;
              final Color bgColor;
              if (isCutoffAlert) {
                accentColor = TuLojitaBrandColors.danger;
                bgColor = TuLojitaBrandColors.dangerBg;
              } else if (isClosingWarn) {
                accentColor = TuLojitaBrandColors.amber700;
                bgColor = TuLojitaBrandColors.amber50;
              } else if (isCurrent) {
                accentColor = TuLojitaBrandColors.indigo600;
                bgColor = TuLojitaBrandColors.indigo50;
              } else if (isCompleted) {
                accentColor = TuLojitaBrandColors.positive;
                bgColor = TuLojitaBrandColors.positiveBg;
              } else {
                accentColor = TuLojitaBrandColors.inkSecondary;
                bgColor = TuLojitaBrandColors.canvas;
              }

              return Expanded(
                child: InkWell(
                  onTap: step.onTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 2,
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: bgColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isCurrent
                                  ? accentColor
                                  : accentColor.withValues(alpha: 0.35),
                              width: isCurrent ? 1.8 : 1,
                            ),
                          ),
                          child: Icon(
                            isCompleted ? Icons.check_rounded : step.icon,
                            size: 16,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          step.badge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight:
                                isCurrent ? FontWeight.w800 : FontWeight.w700,
                            color: isCurrent
                                ? accentColor
                                : TuLojitaBrandColors.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          step.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: isCurrent
                                ? accentColor
                                : TuLojitaBrandColors.inkSecondary,
                          ),
                        ),
                        Text(
                          step.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9.5,
                            color: TuLojitaBrandColors.inkSecondary
                                .withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: TuLojitaBrandColors.canvas,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: TuLojitaBrandColors.borderSubtle),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: TuLojitaBrandColors.indigo600,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    footerText,
                    style: const TextStyle(
                      fontSize: 11,
                      color: TuLojitaBrandColors.inkSecondary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineStepData {
  final String badge;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _TimelineStepData({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
}
