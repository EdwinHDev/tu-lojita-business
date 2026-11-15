import 'package:flutter/material.dart';
import 'package:tu_lojita_business/core/theme/app_theme.dart';
import 'package:tu_lojita_business/core/widgets/contextual_help_sheet.dart';

/// Catálogo unificado de guías contextuales para el módulo de Comisiones y Deudas.
class CommissionGuidesCatalog {
  const CommissionGuidesCatalog._();

  static int recommendedAdvanceHours(int bufferHours) =>
      bufferHours > 6 ? bufferHours : 6;

  static void showWeeklyCycleOverview(
    BuildContext context, {
    required int bufferHours,
  }) {
    final safeBuffer = bufferHours < 0 ? 0 : bufferHours;
    final recHours = recommendedAdvanceHours(safeBuffer);
    final marginNote = safeBuffer > 0
        ? 'Margen mínimo de confirmación: debes reportar al menos $safeBuffer horas antes del miércoles 11:59 PM VET para quedar cubierto si el administrador revisa luego.'
        : 'Todo reporte se verifica manualmente por orden de llegada antes del cierre del miércoles.';

    showContextualHelpSheet(
      context,
      title: '¿Cómo funciona el cobro semanal?',
      explanation:
          'Tu tienda nunca se suspende de sorpresa ni en lunes. Cada semana tiene dos momentos claros: del jueves al domingo acumulas ventas con calma, y del lunes al miércoles se abre tu ventana amigable para ponerte al día.',
      bulletPoints: [
        'Jueves a Domingo (Acumulación): Tus ventas suman comisión normalmente sin cobros vencidos ni pausas.',
        'Lunes 00:00 VET (Inicio de pago): Abre tu período de pago Lun–Mié. El lunes NO es fecha de corte ni suspensión.',
        'Miércoles recomendado (al menos $recHours horas antes): Cada pago se verifica manualmente; pagar con tiempo asegura tu confirmación sin contratiempos.',
        'Miércoles 11:59 PM VET (Cierre semanal): Si termina el miércoles sin pago confirmado (o reportaste demasiado cerca del cierre sin margen de verificación), se aplica recargo y una pausa temporal que se levanta apenas se aprueba tu pago.',
      ],
      example: marginNote,
      icon: Icons.event_repeat_rounded,
      color: TuLojitaBrandColors.indigo600,
    );
  }

  static void showAccumulationVsCollection(BuildContext context) {
    showContextualHelpSheet(
      context,
      title: '¿Qué significa "En acumulación"?',
      explanation:
          'Entre jueves y domingo tus pedidos siguen sumando el porcentaje de comisión acordado, pero todavía no estás en período de vencimiento ni tienes facturas por vencer hoy.',
      bulletPoints: [
        'El lunes a primera hora se consolida lo acumulado de la semana y se abre el período de pago de lunes a miércoles.',
        'Si lo prefieres, puedes adelantar tu pago desde aquí mismo o esperar con calma al lunes.',
        'Durante jueves a domingo tu catálogo opera con total normalidad sin recargos.',
      ],
      example:
          'Ejemplo: si vendes el viernes y sábado, el domingo verás un recordatorio amistoso avisando que el lunes abre tu período de pago Lun–Mié.',
      icon: Icons.savings_outlined,
      color: TuLojitaBrandColors.indigo600,
    );
  }

  static void showVerificationBuffer(
    BuildContext context, {
    required int bufferHours,
  }) {
    final safeBuffer = bufferHours < 0 ? 0 : bufferHours;
    final recHours = recommendedAdvanceHours(safeBuffer);

    showContextualHelpSheet(
      context,
      title: '¿Por qué pagar al menos $recHours h antes?',
      explanation:
          'Todos los pagos móviles, transferencias y Zelle se validan de forma manual por nuestro equipo para proteger tu tienda contra errores de referencia.',
      bulletPoints: [
        'Procura realizar y reportar tu pago al menos $recHours horas antes del miércoles a las 11:59 PM VET.',
        safeBuffer > 0
            ? 'Los comprobantes enviados dentro de las últimas $safeBuffer horas antes del cierre corren riesgo: si no alcanzan a confirmarse antes de las 11:59 PM VET, igualmente se aplicará el recargo y pausa temporal.'
            : 'Reportar temprano evita congestión de última hora el miércoles por la noche.',
        'Una vez que subes tu comprobante a tiempo, tu estado pasa a "Pago en revisión".',
      ],
      example:
          'Si el cierre es el miércoles a las 11:59 PM VET, paga y sube tu comprobante a más tardar el miércoles a las 5:59 PM VET para ir 100% tranquilo.',
      icon: Icons.verified_user_outlined,
      color: TuLojitaBrandColors.amber700,
    );
  }

  static void showGraceAndSuspension(
    BuildContext context, {
    String? fineRuleSummary,
  }) {
    showContextualHelpSheet(
      context,
      title: '¿Cuándo se aplica la multa o pausa?',
      explanation:
          'La multa por mora y la pausa temporal del catálogo solo ocurren si finaliza el miércoles a las 11:59 PM VET sin un pago confirmado (o sin un reporte enviado con suficiente margen de verificación).',
      bulletPoints: [
        'Durante la pausa temporal, tus clientes no ven tu tienda disponible hasta regularizar el saldo.',
        if (fineRuleSummary != null && fineRuleSummary.trim().isNotEmpty)
          'Regla de recargo configurada: $fineRuleSummary.',
        'En cuanto reportas el saldo total y nuestro equipo aprueba el comprobante, tu tienda se reactiva automáticamente al instante.',
      ],
      example:
          'No pierdes tus productos, historial ni clientes durante una pausa temporal: todo vuelve exactamente igual al aprobarse tu pago.',
      icon: Icons.storefront_outlined,
      color: TuLojitaBrandColors.danger,
    );
  }
}
