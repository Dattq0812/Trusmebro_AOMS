import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

int parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

int? parseNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

double parseDouble(dynamic value, {double fallback = 0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? fallback;
  return fallback;
}

DateTime? parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value.toLocal();
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value.trim())?.toLocal();
  }
  return null;
}

final _currencyFormat = NumberFormat('#,##0', 'en_US');
final _decimalFormat = NumberFormat('#,##0.##', 'en_US');

String formatCurrency(num amount) {
  final rounded = amount.round();
  return '${_currencyFormat.format(rounded).replaceAll(',', '.')} đ';
}

String formatNumber(num value) {
  return _decimalFormat.format(value);
}

String formatArea(num area) {
  return '${formatNumber(area)} m²';
}

String formatDate(DateTime? date, {String fallback = '—'}) {
  if (date == null) return fallback;
  return DateFormat('dd/MM/yyyy').format(date);
}

String formatDateTime(DateTime? date, {String fallback = '—'}) {
  if (date == null) return fallback;
  return DateFormat('dd/MM/yyyy HH:mm').format(date);
}

String formatTimeRange(DateTime? start, DateTime? end) {
  if (start == null || end == null) return '—';
  final datePart = DateFormat('dd/MM/yyyy').format(start);
  final startTime = DateFormat('HH:mm').format(start);
  final endTime = DateFormat('HH:mm').format(end);
  if (start.year == end.year &&
      start.month == end.month &&
      start.day == end.day) {
    return '$datePart • $startTime - $endTime';
  }
  return '${formatDateTime(start)} → ${formatDateTime(end)}';
}

String formatIsoDate(DateTime date) {
  return DateFormat('yyyy-MM-dd').format(date);
}

String formatTimeOfDay(TimeOfDay time) {
  final hh = time.hour.toString().padLeft(2, '0');
  final mm = time.minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}

/// Formats a local [DateTime] into ISO-8601 with explicit timezone offset
/// (e.g. `2026-12-20T09:00:00+07:00`) as required by AOMS backend validators.
String formatIsoWithOffset(DateTime dateTime) {
  final local = dateTime.toLocal();
  final offset = local.timeZoneOffset;
  final sign = offset.isNegative ? '-' : '+';
  final absMinutes = offset.inMinutes.abs();
  final offsetHours = (absMinutes ~/ 60).toString().padLeft(2, '0');
  final offsetMins = (absMinutes % 60).toString().padLeft(2, '0');
  final core = DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(local);
  return '$core$sign$offsetHours:$offsetMins';
}

String formatMonthLabel(String yyyyMm) {
  final parts = yyyyMm.split('-');
  if (parts.length == 2) {
    return 'Tháng ${parts[1]}/${parts[0]}';
  }
  return yyyyMm;
}

String trimTimeSeconds(String rawTime) {
  final parts = rawTime.split(':');
  if (parts.length >= 2) {
    return '${parts[0]}:${parts[1]}';
  }
  return rawTime;
}
