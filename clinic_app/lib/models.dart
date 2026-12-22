// Plain Dart classes for the JSON the API sends back.
// Each one has a fromJson factory that turns a decoded JSON map into an object.

class Service {
  Service({
    required this.id,
    required this.name,
    required this.durationMinutes,
    required this.price,
    required this.doctorName,
    required this.department,
  });

  final int id;
  final String name;
  final int durationMinutes;
  final double price;
  final String doctorName;
  final String department;

  factory Service.fromJson(Map<String, dynamic> json) => Service(
        id: json['id'] as int,
        name: json['name'] as String,
        durationMinutes: json['durationMinutes'] as int,
        price: (json['price'] as num).toDouble(),
        doctorName: json['doctorName'] as String,
        department: json['department'] as String,
      );
}

class Slot {
  Slot({required this.startTime, required this.endTime});

  final String startTime; // e.g. "09:00:00"
  final String endTime;

  factory Slot.fromJson(Map<String, dynamic> json) => Slot(
        startTime: json['startTime'] as String,
        endTime: json['endTime'] as String,
      );
}

class Appointment {
  Appointment({
    required this.referenceCode,
    required this.serviceId,
    required this.serviceName,
    required this.doctorName,
    required this.department,
    required this.price,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.patientName,
    required this.phoneNumber,
    required this.emailOrIc,
    required this.notes,
    required this.status,
  });

  final String referenceCode;
  final int serviceId;
  final String serviceName;
  final String doctorName;
  final String department;
  final double price;
  final String date; // e.g. "2026-12-28"
  final String startTime;
  final String endTime;
  final String patientName;
  final String phoneNumber;
  final String emailOrIc;
  final String? notes;
  final String status; // Confirmed, Completed or Cancelled

  // Only Confirmed bookings can be rescheduled or cancelled (the API enforces this too).
  bool get canChange => status == 'Confirmed';

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
        referenceCode: json['referenceCode'] as String,
        serviceId: json['serviceId'] as int,
        serviceName: json['serviceName'] as String,
        doctorName: json['doctorName'] as String,
        department: json['department'] as String,
        price: (json['price'] as num).toDouble(),
        date: json['date'] as String,
        startTime: json['startTime'] as String,
        endTime: json['endTime'] as String,
        patientName: json['patientName'] as String,
        phoneNumber: json['phoneNumber'] as String,
        emailOrIc: json['emailOrIc'] as String,
        notes: json['notes'] as String?,
        status: json['status'] as String,
      );
}

// Report 1: bookings and projected revenue per service
class RevenueRow {
  RevenueRow({
    required this.serviceName,
    required this.confirmedBookings,
    required this.completedBookings,
    required this.totalBookings,
    required this.totalRevenue,
  });

  final String serviceName;
  final int confirmedBookings;
  final int completedBookings;
  final int totalBookings;
  final double totalRevenue;

  factory RevenueRow.fromJson(Map<String, dynamic> json) => RevenueRow(
        serviceName: json['serviceName'] as String,
        confirmedBookings: json['confirmedBookings'] as int,
        completedBookings: json['completedBookings'] as int,
        totalBookings: json['totalBookings'] as int,
        totalRevenue: (json['totalRevenue'] as num).toDouble(),
      );
}

// Report 2: one row of the appointment log
class LogRow {
  LogRow({
    required this.referenceCode,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.patientName,
    required this.serviceName,
    required this.doctorName,
    required this.status,
  });

  final String referenceCode;
  final String date;
  final String startTime;
  final String endTime;
  final String patientName;
  final String serviceName;
  final String doctorName;
  final String status;

  factory LogRow.fromJson(Map<String, dynamic> json) => LogRow(
        referenceCode: json['referenceCode'] as String,
        date: json['date'] as String,
        startTime: json['startTime'] as String,
        endTime: json['endTime'] as String,
        patientName: json['patientName'] as String,
        serviceName: json['serviceName'] as String,
        doctorName: json['doctorName'] as String,
        status: json['status'] as String,
      );
}
