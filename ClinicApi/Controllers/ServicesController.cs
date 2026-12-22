using ClinicApi.Data;
using ClinicApi.Dtos;
using ClinicApi.Helpers;
using ClinicApi.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace ClinicApi.Controllers;

[ApiController]
[Route("api/services")]
public class ServicesController(ClinicDbContext db) : ControllerBase
{
    // GET /api/services
    // All clinic services with their price, duration and doctor.
    [HttpGet]
    public async Task<ActionResult<List<ServiceDto>>> GetServices()
    {
        var services = await db.Services
            .Include(s => s.Doctor)
            .OrderBy(s => s.Id)
            .ToListAsync();

        return services.Select(ServiceDto.From).ToList();
    }

    // GET /api/services/1/slots?date=2026-12-28
    // The free time slots for one service on one day.
    [HttpGet("{id}/slots")]
    public async Task<ActionResult<List<SlotDto>>> GetAvailableSlots(int id, DateOnly? date)
    {
        if (date is null)
            return BadRequest(new ErrorDto("Please choose a date."));

        var service = await db.Services.FirstOrDefaultAsync(s => s.Id == id);
        if (service is null)
            return NotFound(new ErrorDto("That service doesn't exist."));

        // Times this doctor is already booked that day (cancelled bookings free the slot again)
        var takenTimes = await db.Appointments
            .Where(a => a.DoctorId == service.DoctorId
                        && a.Date == date.Value
                        && a.Status != AppointmentStatus.Cancelled)
            .Select(a => a.StartTime)
            .ToListAsync();

        var freeSlots = ClinicSchedule.AllStartTimes(service.DurationMinutes)
            .Where(start => !takenTimes.Contains(start))
            .Where(start => !ClinicSchedule.IsInPast(date.Value, start))
            .Select(start => new SlotDto(start, start.AddMinutes(service.DurationMinutes)))
            .ToList();

        // An empty list is a normal answer ("no slots left"), not an error.
        return freeSlots;
    }
}
