// Every call to the .NET API goes through this file.

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'format.dart';
import 'models.dart';

/// An error from the API, with a message we can show to the patient.
class ApiException implements Exception {
  ApiException(this.statusCode, this.message);

  final int statusCode; // 0 means we couldn't reach the server at all
  final String message;

  /// 409 Conflict = someone else booked this slot first.
  bool get isSlotTaken => statusCode == 409;

  @override
  String toString() => message;
}

class Api {
  // The ClinicApi project, started with "dotnet run"
  static const baseUrl = 'http://localhost:5157/api';
  static const _jsonHeaders = {'Content-Type': 'application/json'};

  // ----- Services and slots -----

  static Future<List<Service>> getServices() async {
    final List<dynamic> data = await _send(() => http.get(_uri('/services')));
    return data.map((e) => Service.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<Slot>> getSlots(int serviceId, DateTime date) async {
    final List<dynamic> data = await _send(
        () => http.get(_uri('/services/$serviceId/slots', {'date': apiDate(date)})));
    return data.map((e) => Slot.fromJson(e as Map<String, dynamic>)).toList();
  }

  // ----- Appointments -----

  static Future<Appointment> book({
    required int serviceId,
    required DateTime date,
    required String startTime,
    required String patientName,
    required String phoneNumber,
    required String emailOrIc,
    String? notes,
  }) async {
    final body = jsonEncode({
      'serviceId': serviceId,
      'date': apiDate(date),
      'startTime': startTime,
      'patientName': patientName,
      'phoneNumber': phoneNumber,
      'emailOrIc': emailOrIc,
      'notes': notes,
    });
    final Map<String, dynamic> data = await _send(
        () => http.post(_uri('/appointments'), headers: _jsonHeaders, body: body));
    return Appointment.fromJson(data);
  }

  /// Pass either a phone number or a booking reference.
  static Future<List<Appointment>> findBookings({String? phone, String? reference}) async {
    final query = <String, String>{
      if (phone != null) 'phone': phone,
      if (reference != null) 'reference': reference,
    };
    final List<dynamic> data = await _send(() => http.get(_uri('/appointments', query)));
    return data.map((e) => Appointment.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<Appointment> reschedule(String reference, DateTime date, String startTime) async {
    final body = jsonEncode({'date': apiDate(date), 'startTime': startTime});
    final Map<String, dynamic> data = await _send(() => http.put(
        _uri('/appointments/${Uri.encodeComponent(reference)}/reschedule'),
        headers: _jsonHeaders,
        body: body));
    return Appointment.fromJson(data);
  }

  static Future<Appointment> cancel(String reference) async {
    final Map<String, dynamic> data = await _send(
        () => http.put(_uri('/appointments/${Uri.encodeComponent(reference)}/cancel')));
    return Appointment.fromJson(data);
  }

  /// Clinic staff: mark a visit as done.
  static Future<Appointment> complete(String reference) async {
    final Map<String, dynamic> data = await _send(
        () => http.put(_uri('/appointments/${Uri.encodeComponent(reference)}/complete')));
    return Appointment.fromJson(data);
  }

  // ----- Reports (from/to are optional: null means "all dates") -----

  static Future<List<RevenueRow>> revenueReport(DateTime? from, DateTime? to) async {
    final List<dynamic> data =
        await _send(() => http.get(_uri('/reports/revenue', _range(from, to))));
    return data.map((e) => RevenueRow.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<LogRow>> appointmentLog(DateTime? from, DateTime? to) async {
    final List<dynamic> data =
        await _send(() => http.get(_uri('/reports/appointments', _range(from, to))));
    return data.map((e) => LogRow.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Link to a CSV file. report is "revenue" or "appointments".
  static Uri csvUrl(String report, DateTime? from, DateTime? to) =>
      _uri('/reports/$report/csv', _range(from, to));

  // ----- helpers -----

  static Map<String, String> _range(DateTime? from, DateTime? to) => {
        if (from != null) 'from': apiDate(from),
        if (to != null) 'to': apiDate(to),
      };

  static Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$baseUrl$path');
    return query == null || query.isEmpty ? uri : uri.replace(queryParameters: query);
  }

  /// Sends a request. Returns the decoded JSON on success,
  /// or throws an ApiException with a friendly message.
  static Future<dynamic> _send(Future<http.Response> Function() request) async {
    http.Response? response;
    try {
      response = await request();
    } catch (_) {
      // No answer at all (API not running, wrong address, CORS): handled just below
    }
    if (response == null) {
      throw ApiException(0, "Can't reach the clinic server. Please check that the API is running.");
    }

    final body = _decode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) return body;
    throw ApiException(response.statusCode, _errorMessage(body, response.statusCode));
  }

  static dynamic _decode(String text) {
    if (text.isEmpty) return null;
    try {
      return jsonDecode(text);
    } catch (_) {
      return null; // not JSON
    }
  }

  // Our API errors look like {"message": "..."}.
  // ASP.NET's own format errors look like {"title": "..."}.
  static String _errorMessage(dynamic body, int statusCode) {
    if (body is Map && body['message'] is String) return body['message'] as String;
    if (body is Map && body['title'] is String) return body['title'] as String;
    return 'Something went wrong (error $statusCode). Please try again.';
  }
}
