using System;
using Microsoft.EntityFrameworkCore.Migrations;
using Npgsql.EntityFrameworkCore.PostgreSQL.Metadata;

#nullable disable

#pragma warning disable CA1814 // Prefer jagged arrays over multidimensional

namespace ClinicApi.Migrations;

/// <inheritdoc />
public partial class _20261221160632_InitialCreate : Migration
{
    /// <inheritdoc />
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.CreateTable(
            name: "Doctors",
            columns: table => new
            {
                Id = table.Column<int>(type: "integer", nullable: false)
                    .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                Name = table.Column<string>(type: "text", nullable: false),
                Department = table.Column<string>(type: "text", nullable: false)
            },
            constraints: table =>
            {
                table.PrimaryKey("PK_Doctors", x => x.Id);
            });

        migrationBuilder.CreateTable(
            name: "Services",
            columns: table => new
            {
                Id = table.Column<int>(type: "integer", nullable: false)
                    .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                Name = table.Column<string>(type: "text", nullable: false),
                DurationMinutes = table.Column<int>(type: "integer", nullable: false),
                Price = table.Column<decimal>(type: "numeric", nullable: false),
                DoctorId = table.Column<int>(type: "integer", nullable: false)
            },
            constraints: table =>
            {
                table.PrimaryKey("PK_Services", x => x.Id);
                table.ForeignKey(
                    name: "FK_Services_Doctors_DoctorId",
                    column: x => x.DoctorId,
                    principalTable: "Doctors",
                    principalColumn: "Id",
                    onDelete: ReferentialAction.Cascade);
            });

        migrationBuilder.CreateTable(
            name: "Appointments",
            columns: table => new
            {
                Id = table.Column<int>(type: "integer", nullable: false)
                    .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                ReferenceCode = table.Column<string>(type: "text", nullable: false),
                ClinicServiceId = table.Column<int>(type: "integer", nullable: false),
                DoctorId = table.Column<int>(type: "integer", nullable: false),
                Date = table.Column<DateOnly>(type: "date", nullable: false),
                StartTime = table.Column<TimeOnly>(type: "time without time zone", nullable: false),
                PatientName = table.Column<string>(type: "text", nullable: false),
                PhoneNumber = table.Column<string>(type: "text", nullable: false),
                EmailOrIc = table.Column<string>(type: "text", nullable: false),
                Notes = table.Column<string>(type: "text", nullable: true),
                Status = table.Column<string>(type: "text", nullable: false),
                CreatedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: false)
            },
            constraints: table =>
            {
                table.PrimaryKey("PK_Appointments", x => x.Id);
                table.ForeignKey(
                    name: "FK_Appointments_Doctors_DoctorId",
                    column: x => x.DoctorId,
                    principalTable: "Doctors",
                    principalColumn: "Id",
                    onDelete: ReferentialAction.Cascade);
                table.ForeignKey(
                    name: "FK_Appointments_Services_ClinicServiceId",
                    column: x => x.ClinicServiceId,
                    principalTable: "Services",
                    principalColumn: "Id",
                    onDelete: ReferentialAction.Cascade);
            });

        migrationBuilder.InsertData(
            table: "Doctors",
            columns: new[] { "Id", "Department", "Name" },
            values: new object[,]
            {
                { 1, "General Practice", "Dr. Tan Wei Ming" },
                { 2, "Dental", "Dr. Nurul Aisyah" },
                { 3, "Health Screening", "Dr. Rajesh Kumar" }
            });

        migrationBuilder.InsertData(
            table: "Services",
            columns: new[] { "Id", "DoctorId", "DurationMinutes", "Name", "Price" },
            values: new object[,]
            {
                { 1, 1, 30, "General Consultation", 60m },
                { 2, 2, 45, "Dental Scaling", 150m },
                { 3, 3, 60, "Health Screening", 250m }
            });

        migrationBuilder.CreateIndex(
            name: "IX_Appointments_ClinicServiceId",
            table: "Appointments",
            column: "ClinicServiceId");

        migrationBuilder.CreateIndex(
            name: "IX_Appointments_DoctorId_Date_StartTime",
            table: "Appointments",
            columns: new[] { "DoctorId", "Date", "StartTime" },
            unique: true,
            filter: "\"Status\" <> 'Cancelled'");

        migrationBuilder.CreateIndex(
            name: "IX_Appointments_ReferenceCode",
            table: "Appointments",
            column: "ReferenceCode",
            unique: true);

        migrationBuilder.CreateIndex(
            name: "IX_Services_DoctorId",
            table: "Services",
            column: "DoctorId");
    }

    /// <inheritdoc />
    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.DropTable(
            name: "Appointments");

        migrationBuilder.DropTable(
            name: "Services");

        migrationBuilder.DropTable(
            name: "Doctors");
    }
}
