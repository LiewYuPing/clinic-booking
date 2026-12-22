using ClinicApi.Models;

namespace ClinicApi.Dtos;

// DTOs ("data transfer objects") are the shapes the API sends and receives.
// We return these instead of the database models, so we choose exactly which
// fields go out, and we avoid loops like Appointment -> Doctor -> Appointment.

// Every error the API returns looks like { "message": "..." },
// so the Flutter app can always show error.message to the patient.
public record ErrorDto(string Message);

public record ServiceDto(
    int Id,
    string Name,
    int DurationMinutes,
    decimal Price,
    int DoctorId,
    string DoctorName,
    string Department)
{
    public static ServiceDto From(ClinicService s) =>
        new(s.Id, s.Name, s.DurationMinutes, s.Price, s.DoctorId,
            s.Doctor?.Name ?? "", s.Doctor?.Department ?? "");
}

public record SlotDto(TimeOnly StartTime, TimeOnly EndTime);

// Request fields are nullable (string?) because a client might leave them out.
// The controller checks them itself and replies with a clear message.
public record BookAppointmentRequest(
    int ServiceId,
    DateOnly? Date,
    TimeOnly? StartTime,
    string? PatientName,
    string? PhoneNumber,
    string? EmailOrIc,
    string? Notes);

public record RescheduleRequest(DateOnly? Date, TimeOnly? StartTime);

public record AppointmentDto(
    string ReferenceCode,
    int ServiceId,
    string ServiceName,
    string DoctorName,
    string Department,
    decimal Price,
    DateOnly Date,
    TimeOnly StartTime,
    TimeOnly EndTime,
    string PatientName,
    string PhoneNumber,
    string EmailOrIc,
    string? Notes,
    AppointmentStatus Status)
{
    public static AppointmentDto From(Appointment a)
    {
        var duration = a.ClinicService?.DurationMinutes ?? 0;
        return new(
            a.ReferenceCode, a.ClinicServiceId,
            a.ClinicService?.Name ?? "", a.Doctor?.Name ?? "", a.Doctor?.Department ?? "",
            a.ClinicService?.Price ?? 0,
            a.Date, a.StartTime, a.StartTime.AddMinutes(duration),
            a.PatientName, a.PhoneNumber, a.EmailOrIc, a.Notes, a.Status);
    }
}

// Report 1: bookings and projected revenue per service
public record RevenueRow(
    int ServiceId,
    string ServiceName,
    decimal Price,
    int ConfirmedBookings,
    int CompletedBookings,
    int TotalBookings,
    decimal TotalRevenue);

// Report 2: the appointment log (one row per booking)
public record AppointmentLogRow(
    string ReferenceCode,
    DateOnly Date,
    TimeOnly StartTime,
    TimeOnly EndTime,
    string PatientName,
    string ServiceName,
    string DoctorName,
    AppointmentStatus Status);
