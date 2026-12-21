using ClinicApi.Models;
using Microsoft.EntityFrameworkCore;

namespace ClinicApi.Data;

public class ClinicDbContext(DbContextOptions<ClinicDbContext> options) : DbContext(options)
{
    public DbSet<Doctor> Doctors => Set<Doctor>();
    public DbSet<ClinicService> Services => Set<ClinicService>();
    public DbSet<Appointment> Appointments => Set<Appointment>();

    protected override void OnModelCreating(ModelBuilder b)
    {
        b.Entity<Appointment>().Property(a => a.Status).HasConversion<string>();
        b.Entity<Appointment>().HasIndex(a => a.ReferenceCode).IsUnique();

        // Double-booking guard: the DATABASE allows only one active booking
        // per doctor per date and time, even if two requests arrive together.
        b.Entity<Appointment>()
            .HasIndex(a => new { a.DoctorId, a.Date, a.StartTime })
            .IsUnique()
            .HasFilter("\"Status\" <> 'Cancelled'");

        b.Entity<Doctor>().HasData(
            new Doctor { Id = 1, Name = "Dr. Tan Wei Ming", Department = "General Practice" },
            new Doctor { Id = 2, Name = "Dr. Nurul Aisyah", Department = "Dental" },
            new Doctor { Id = 3, Name = "Dr. Rajesh Kumar", Department = "Health Screening"}
        );

        b.Entity<ClinicService>().HasData(
            new ClinicService { Id = 1, Name = "General Consultation", DurationMinutes = 30, Price = 60m, DoctorId = 1 },
            new ClinicService { Id = 2, Name = "Dental Scaling", DurationMinutes = 45, Price = 150m, DoctorId = 2 },
            new ClinicService { Id = 3, Name = "Health Screening", DurationMinutes = 60, Price = 250m, DoctorId = 3 }
        );
    }
}