using System.Net.Mail;
using System.Security.Cryptography;
using ClinicApi.Data;
using ClinicApi.Dtos;
using ClinicApi.Helpers;
using ClinicApi.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Npgsql;

namespace ClinicApi.Controllers;

[ApiController]
[Route("api/appointments")]
public class AppointmentsController(ClinicDbContext db) : ControllerBase
{
    private const string SlotTakenMessage =
        "Sorry, this time slot has just been taken. Please choose another slot.";

    // POST /api/appointments
    // Book a new appointment. Returns 201 with the booking (including its reference code).
    [HttpPost]
    public async Task<ActionResult<AppointmentDto>> Book(BookAppointmentRequest request)
    {
        // 1. Check the patient's details
        var name = request.PatientName?.Trim() ?? "";
        var phone = CleanPhone(request.PhoneNumber);
        var emailOrIc = request.EmailOrIc?.Trim() ?? "";
        var notes = string.IsNullOrWhiteSpace(request.Notes) ? null : request.Notes.Trim();

        var detailsError = CheckPatientDetails(name, phone, emailOrIc, notes);
        if (detailsError is not null)
            return BadRequest(new ErrorDto(detailsError));

        if (request.Date is null || request.StartTime is null)
            return BadRequest(new ErrorDto("Please choose a date and a time slot."));
        var date = request.Date.Value;
        var startTime = request.StartTime.Value;

        // 2. Check the service and the slot
        var service = await db.Services
            .Include(s => s.Doctor)
            .FirstOrDefaultAsync(s => s.Id == request.ServiceId);
        if (service is null)
            return NotFound(new ErrorDto("That service doesn't exist."));

        var slotError = CheckSlot(service, date, startTime);
        if (slotError is not null)
            return BadRequest(new ErrorDto(slotError));

        // 3. Friendly check: is the slot already taken?
        if (await IsSlotTaken(service.DoctorId, date, startTime))
            return Conflict(new ErrorDto(SlotTakenMessage));

        // 4. Save the booking
        var appointment = new Appointment
        {
            ReferenceCode = await NewReferenceCode(),
            ClinicServiceId = service.Id,
            ClinicService = service,
            DoctorId = service.DoctorId,
            Doctor = service.Doctor,
            Date = date,
            StartTime = startTime,
            PatientName = name,
            PhoneNumber = phone,
            EmailOrIc = emailOrIc,
            Notes = notes,
        };
        db.Appointments.Add(appointment);

        try
        {
            await db.SaveChangesAsync();
        }
        catch (DbUpdateException ex) when (IsDoubleBooking(ex))
        {
            // Two patients passed step 3 at the same moment.
            // The unique index in PostgreSQL let only one of them in.
            return Conflict(new ErrorDto(SlotTakenMessage));
        }

        return CreatedAtAction(nameof(Find), new { reference = appointment.ReferenceCode },
            AppointmentDto.From(appointment));
    }

    // GET /api/appointments?phone=0123456789
    // GET /api/appointments?reference=CLN-7KQ2XM
    // "My Bookings": look up bookings by phone number or reference code.
    [HttpGet]
    public async Task<ActionResult<List<AppointmentDto>>> Find(string? phone, string? reference)
    {
        IQueryable<Appointment> query = db.Appointments
            .Include(a => a.ClinicService)
            .Include(a => a.Doctor);

        if (!string.IsNullOrWhiteSpace(reference))
        {
            var code = reference.Trim().ToUpperInvariant();
            query = query.Where(a => a.ReferenceCode == code);
        }
        else if (!string.IsNullOrWhiteSpace(phone))
        {
            var digits = CleanPhone(phone);
            query = query.Where(a => a.PhoneNumber == digits);
        }
        else
        {
            return BadRequest(new ErrorDto("Please enter a phone number or a booking reference."));
        }

        var appointments = await query
            .OrderByDescending(a => a.Date)
            .ThenByDescending(a => a.StartTime)
            .ToListAsync();

        // An empty list means "no bookings found", which the app shows as an empty state.
        return appointments.Select(AppointmentDto.From).ToList();
    }

    // PUT /api/appointments/CLN-7KQ2XM/reschedule
    // Body: { "date": "2026-12-29", "startTime": "10:00:00" }
    [HttpPut("{reference}/reschedule")]
    public async Task<ActionResult<AppointmentDto>> Reschedule(string reference, RescheduleRequest request)
    {
        var appointment = await FindByReference(reference);
        if (appointment is null)
            return NotFound(new ErrorDto("Booking not found."));

        // Rule: only Confirmed bookings can be rescheduled
        if (appointment.Status != AppointmentStatus.Confirmed)
            return BadRequest(new ErrorDto(
                $"This booking is already {appointment.Status.ToString().ToLower()}, so it can't be rescheduled."));

        if (request.Date is null || request.StartTime is null)
            return BadRequest(new ErrorDto("Please choose a new date and time slot."));
        var date = request.Date.Value;
        var startTime = request.StartTime.Value;

        if (date == appointment.Date && startTime == appointment.StartTime)
            return BadRequest(new ErrorDto("That is already your booked time."));

        var slotError = CheckSlot(appointment.ClinicService!, date, startTime);
        if (slotError is not null)
            return BadRequest(new ErrorDto(slotError));

        if (await IsSlotTaken(appointment.DoctorId, date, startTime))
            return Conflict(new ErrorDto(SlotTakenMessage));

        appointment.Date = date;
        appointment.StartTime = startTime;

        try
        {
            await db.SaveChangesAsync();
        }
        catch (DbUpdateException ex) when (IsDoubleBooking(ex))
        {
            return Conflict(new ErrorDto(SlotTakenMessage));
        }

        return AppointmentDto.From(appointment);
    }

    // PUT /api/appointments/CLN-7KQ2XM/cancel
    // Cancelling frees the slot, because the unique index ignores cancelled bookings.
    [HttpPut("{reference}/cancel")]
    public Task<ActionResult<AppointmentDto>> Cancel(string reference) =>
        ChangeStatus(reference, AppointmentStatus.Cancelled);

    // PUT /api/appointments/CLN-7KQ2XM/complete
    // For clinic staff: mark the visit as done.
    [HttpPut("{reference}/complete")]
    public Task<ActionResult<AppointmentDto>> Complete(string reference) =>
        ChangeStatus(reference, AppointmentStatus.Completed);

    // ----- helpers (private, so they are not API endpoints) -----

    private async Task<ActionResult<AppointmentDto>> ChangeStatus(string reference, AppointmentStatus newStatus)
    {
        var appointment = await FindByReference(reference);
        if (appointment is null)
            return NotFound(new ErrorDto("Booking not found."));

        // Rule: Completed and Cancelled bookings can't be changed any more
        if (appointment.Status != AppointmentStatus.Confirmed)
            return BadRequest(new ErrorDto(
                $"This booking is already {appointment.Status.ToString().ToLower()}, so it can't be changed."));

        appointment.Status = newStatus;
        await db.SaveChangesAsync();
        return AppointmentDto.From(appointment);
    }

    private Task<Appointment?> FindByReference(string reference)
    {
        var code = reference.Trim().ToUpperInvariant();
        return db.Appointments
            .Include(a => a.ClinicService)
            .Include(a => a.Doctor)
            .FirstOrDefaultAsync(a => a.ReferenceCode == code);
    }

    private Task<bool> IsSlotTaken(int doctorId, DateOnly date, TimeOnly startTime) =>
        db.Appointments.AnyAsync(a =>
            a.DoctorId == doctorId
            && a.Date == date
            && a.StartTime == startTime
            && a.Status != AppointmentStatus.Cancelled);

    // PostgreSQL error 23505 means "unique violation": our double-booking index refused the insert.
    private static bool IsDoubleBooking(DbUpdateException ex) =>
        ex.InnerException is PostgresException { SqlState: PostgresErrorCodes.UniqueViolation };

    private static string? CheckSlot(ClinicService service, DateOnly date, TimeOnly startTime)
    {
        if (!ClinicSchedule.AllStartTimes(service.DurationMinutes).Contains(startTime))
            return "That is not a valid time slot for this service.";

        if (ClinicSchedule.IsInPast(date, startTime))
            return "That time slot is in the past. Please choose a later slot.";

        return null; // null means "no problem"
    }

    private static string? CheckPatientDetails(string name, string phone, string emailOrIc, string? notes)
    {
        if (name.Length == 0) return "Please enter the patient's name.";
        if (name.Length > 100) return "Name must be 100 characters or fewer.";
        if (phone.Length < 9 || phone.Length > 15) return "Please enter a valid phone number.";
        if (!IsEmail(emailOrIc) && !IsIcNumber(emailOrIc))
            return "Please enter a valid email address or a 12-digit IC number.";
        if (notes is not null && notes.Length > 500) return "Notes must be 500 characters or fewer.";
        return null;
    }

    private static bool IsEmail(string value) =>
        value.Contains('@') && MailAddress.TryCreate(value, out _);

    // Malaysian IC, with or without dashes: 900101-14-5678 or 900101145678
    private static bool IsIcNumber(string value)
    {
        var digits = value.Replace("-", "");
        return digits.Length == 12 && digits.All(char.IsDigit);
    }

    // Keep digits only, so "012-345 6789" and "0123456789" are treated as the same number.
    private static string CleanPhone(string? phone) =>
        new string((phone ?? "").Where(char.IsDigit).ToArray());

    // A code like "CLN-7KQ2XM". O/0 and I/1 are left out so patients don't mix them up.
    private async Task<string> NewReferenceCode()
    {
        const string characters = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
        string code;
        do
        {
            code = "CLN-" + RandomNumberGenerator.GetString(characters, 6);
        }
        while (await db.Appointments.AnyAsync(a => a.ReferenceCode == code));

        return code;
    }
}
