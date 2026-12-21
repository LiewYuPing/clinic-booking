namespace ClinicApi.Models;

public class ClinicService
{
    public int Id { get; set; }
    public string Name { get; set; } = "";
    public int DurationMinutes { get; set; }
    public decimal Price { get; set; }
    public int DoctorId { get; set; }
    public Doctor? Doctor { get; set; }
}