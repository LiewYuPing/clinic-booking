using System.Globalization;
using System.Text;
using ClinicApi.Data;
using ClinicApi.Dtos;
using ClinicApi.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace ClinicApi.Controllers;

// The clinic admin summary. Each report comes as JSON (for the Flutter screen)
// and as CSV (for the Export button). from/to are optional: leave them out for "all dates".
[ApiController]
[Route("api/reports")]
public class ReportsController(ClinicDbContext db) : ControllerBase
{
    // GET /api/reports/revenue?from=2026-12-01&to=2026-12-31
    [HttpGet("revenue")]
    public async Task<ActionResult<List<RevenueRow>>> Revenue(DateOnly? from, DateOnly? to)
    {
        if (from > to) return BadRequest(new ErrorDto("The start date must be before the end date."));
        return await BuildRevenueReport(from, to);
    }

    // GET /api/reports/revenue/csv?from=2026-12-01&to=2026-12-31
    [HttpGet("revenue/csv")]
    public async Task<IActionResult> RevenueCsv(DateOnly? from, DateOnly? to)
    {
        if (from > to) return BadRequest(new ErrorDto("The start date must be before the end date."));
        var rows = await BuildRevenueReport(from, to);

        var csv = new StringBuilder();
        csv.AppendLine("Service,Price (RM),Confirmed,Completed,Total Bookings,Total Revenue (RM)");
        foreach (var r in rows)
        {
            csv.AppendLine(CsvLine(r.ServiceName, Money(r.Price), r.ConfirmedBookings,
                r.CompletedBookings, r.TotalBookings, Money(r.TotalRevenue)));
        }
        csv.AppendLine(CsvLine("TOTAL", "", rows.Sum(r => r.ConfirmedBookings), rows.Sum(r => r.CompletedBookings),
            rows.Sum(r => r.TotalBookings), Money(rows.Sum(r => r.TotalRevenue))));

        return CsvFile(csv, "revenue-by-service.csv");
    }

    // GET /api/reports/appointments?from=2026-12-01&to=2026-12-31
    [HttpGet("appointments")]
    public async Task<ActionResult<List<AppointmentLogRow>>> AppointmentLog(DateOnly? from, DateOnly? to)
    {
        if (from > to) return BadRequest(new ErrorDto("The start date must be before the end date."));
        return await BuildAppointmentLog(from, to);
    }

    // GET /api/reports/appointments/csv?from=2026-12-01&to=2026-12-31
    [HttpGet("appointments/csv")]
    public async Task<IActionResult> AppointmentLogCsv(DateOnly? from, DateOnly? to)
    {
        if (from > to) return BadRequest(new ErrorDto("The start date must be before the end date."));
        var rows = await BuildAppointmentLog(from, to);

        var csv = new StringBuilder();
        csv.AppendLine("Date,Time Slot,Patient Name,Service,Doctor,Status,Reference");
        foreach (var r in rows)
        {
            csv.AppendLine(CsvLine(Day(r.Date), $"{Time(r.StartTime)}-{Time(r.EndTime)}", r.PatientName,
                r.ServiceName, r.DoctorName, r.Status, r.ReferenceCode));
        }

        return CsvFile(csv, "appointment-log.csv");
    }

    // ----- building the reports -----

    // Confirmed + Completed bookings count towards revenue. Cancelled ones don't.
    private async Task<List<RevenueRow>> BuildRevenueReport(DateOnly? from, DateOnly? to)
    {
        var services = await db.Services.OrderBy(s => s.Id).ToListAsync();

        var bookings = await InDateRange(from, to)
            .Where(a => a.Status != AppointmentStatus.Cancelled)
            .Select(a => new { a.ClinicServiceId, a.Status })
            .ToListAsync();

        // Every service gets a row, even with 0 bookings
        return services.Select(s =>
        {
            var confirmed = bookings.Count(b => b.ClinicServiceId == s.Id && b.Status == AppointmentStatus.Confirmed);
            var completed = bookings.Count(b => b.ClinicServiceId == s.Id && b.Status == AppointmentStatus.Completed);
            var total = confirmed + completed;
            return new RevenueRow(s.Id, s.Name, s.Price, confirmed, completed, total, total * s.Price);
        }).ToList();
    }

    private async Task<List<AppointmentLogRow>> BuildAppointmentLog(DateOnly? from, DateOnly? to)
    {
        var appointments = await InDateRange(from, to)
            .Include(a => a.ClinicService)
            .Include(a => a.Doctor)
            .OrderBy(a => a.Date)
            .ThenBy(a => a.StartTime)
            .ToListAsync();

        return appointments.Select(a => new AppointmentLogRow(
            a.ReferenceCode, a.Date, a.StartTime,
            a.StartTime.AddMinutes(a.ClinicService?.DurationMinutes ?? 0),
            a.PatientName, a.ClinicService?.Name ?? "", a.Doctor?.Name ?? "", a.Status)).ToList();
    }

    private IQueryable<Appointment> InDateRange(DateOnly? from, DateOnly? to)
    {
        IQueryable<Appointment> query = db.Appointments;
        if (from is not null) query = query.Where(a => a.Date >= from.Value);
        if (to is not null) query = query.Where(a => a.Date <= to.Value);
        return query;
    }

    // ----- CSV helpers -----

    // Joins values into one CSV line. A value with a comma, quote or new line is wrapped in quotes.
    // A value starting with = + - @ gets a ' in front, so Excel won't run it as a formula.
    private static string CsvLine(params object?[] values) =>
        string.Join(",", values.Select(value =>
        {
            var text = Convert.ToString(value, CultureInfo.InvariantCulture) ?? "";
            if (text.Length > 0 && "=+-@".Contains(text[0])) text = "'" + text;
            if (text.Contains(',') || text.Contains('"') || text.Contains('\n'))
                text = "\"" + text.Replace("\"", "\"\"") + "\"";
            return text;
        }));

    private FileContentResult CsvFile(StringBuilder csv, string fileName)
    {
        // The UTF-8 "BOM" at the start makes Excel read names with special characters correctly
        var bytes = Encoding.UTF8.GetPreamble().Concat(Encoding.UTF8.GetBytes(csv.ToString())).ToArray();
        return File(bytes, "text/csv", fileName);
    }

    private static string Money(decimal amount) => amount.ToString("0.00", CultureInfo.InvariantCulture);
    private static string Day(DateOnly date) => date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
    private static string Time(TimeOnly time) => time.ToString("HH:mm", CultureInfo.InvariantCulture);
}
