namespace ClinicApi.Models;

public enum AppointmentStatus { Confirmed, Completed, Cancelled }

public class Appointment
{
    public int Id { get; set; }
    public string ReferenceCode { get; set; } = "";
    public int ClinicServiceId { get; set; }
    public ClinicService? ClinicService { get; set; }
    public int DoctorId { get; set; }
    public Doctor? Doctor { get; set; }
    public DateOnly Date { get; set; }
    public TimeOnly StartTime { get; set; }
    public string PatientName { get; set; } = "";
    public string PhoneNumber { get; set; } = "";
    public string EmailOrIc { get; set; } = "";
    public string? Notes { get; set; }
    public AppointmentStatus Status { get; set; } = AppointmentStatus.Confirmed;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}