/// Utilidades de formato de fecha para asistencia, auditoría y exportación CSV.
class DateUtilsHelper {
  DateUtilsHelper._();

  /// Fecha local normalizada en formato `YYYY-MM-DD`.
  static String toDateKey(DateTime dateTime) {
    final local = dateTime.toLocal();
    final year = local.year.toString().padLeft(4, '0');
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Fecha local de hoy en formato `YYYY-MM-DD`.
  static String todayKey([DateTime? now]) => toDateKey(now ?? DateTime.now());

  /// Formato legible `DD/MM/YYYY HH:mm`.
  static String formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }

  /// Formato legible `DD/MM/YYYY`.
  static String formatDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }
}
