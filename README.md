# Clinic Patient Appointment Booking System

A clinic booking system where patients browse services, check free time slots, book, and manage their appointments, with a clinic admin summary and CSV export.

- **Backend:** C# ASP.NET Core Web API (.NET 11), Entity Framework Core, Npgsql
- **Database:** PostgreSQL
- **Frontend:** Flutter (runs in Chrome)

## Features

| Requirement | Where |
|---|---|
| Browse services with duration, price, doctor and department | **Services** tab |
| Pick a date, see free slots, book with name, phone, email/IC and optional notes | **Book** screen |
| Look up bookings by phone number or reference code, see status | **My Bookings** tab |
| Reschedule or cancel a Confirmed booking | **My Bookings** tab |
| Bookings & projected revenue by service (date range filter) + CSV | **Clinic Admin** tab |
| Daily appointment log (date, time slot, patient, service, status) + CSV | **Clinic Admin** tab |

## How to run

**You need:** .NET 11 SDK, the EF Core tool (`dotnet tool install --global dotnet-ef`), PostgreSQL, and Flutter.

**1. Database**

```bash
createdb clinicdb
```

In `ClinicApi/appsettings.json`, set `Username` in the `Clinic` connection string to your PostgreSQL user.

**2. API** (keep this Terminal window open)

```bash
cd ClinicApi
dotnet ef database update   # creates the tables and the sample doctors and services
dotnet run
```

The API runs at http://localhost:5157. Swagger UI is at http://localhost:5157/swagger.

**3. App** (in a second Terminal window)

```bash
cd clinic_app
flutter pub get
flutter run -d chrome
```

## API endpoints

All errors come back as `{ "message": "..." }`.

| Method | Endpoint | What it does |
|---|---|---|
| GET | `/api/services` | All services with doctor and department |
| GET | `/api/services/{id}/slots?date=2026-12-28` | Free slots for a service on a date |
| POST | `/api/appointments` | Book (returns 201 with a reference code, or 409 if the slot is taken) |
| GET | `/api/appointments?phone=...` or `?reference=...` | My Bookings lookup |
| PUT | `/api/appointments/{reference}/reschedule` | Move a booking to another free slot |
| PUT | `/api/appointments/{reference}/cancel` | Cancel a booking |
| PUT | `/api/appointments/{reference}/complete` | Clinic staff: mark a visit as completed |
| GET | `/api/reports/revenue?from=&to=` | Bookings & revenue by service (add `/csv` for the file) |
| GET | `/api/reports/appointments?from=&to=` | Appointment log (add `/csv` for the file) |

`ClinicApi/ClinicApi.http` has ready-made sample requests.

## Business rules and how they are enforced

**No double booking, including two requests at the same moment.** There are two layers:

1. Before saving, the API checks whether the doctor already has an active booking at that date and time. If so, it returns **409 Conflict** with a clear message.
2. PostgreSQL has a **unique index on (DoctorId, Date, StartTime)** that ignores cancelled bookings. If two requests both pass step 1 at the same moment, the database accepts only one. The API catches the unique-violation error (`23505`) and returns 409 to the other request.

In the app, a 409 shows a "Slot no longer available" dialog and reloads the free slots.

To see it, start the API and run this. Change the date to one in the future. Expect one `201` and four `409`:

```bash
for i in 1 2 3 4 5; do
  curl -s -o /dev/null -w "%{http_code}\n" -X POST http://localhost:5157/api/appointments \
    -H "Content-Type: application/json" \
    -d '{"serviceId":2,"date":"2026-12-30","startTime":"09:00:00","patientName":"Test","phoneNumber":"0120000000","emailOrIc":"test@example.com"}' &
done; wait
```

**No booking in the past.** Past slots are left out of the slot list, and the API rejects them. "Now" is always Malaysia time, whatever time zone the server runs in.

**Only Confirmed bookings can change.** Completed or Cancelled bookings can't be rescheduled, cancelled or completed again. The API returns 400 with a message, and the app hides the buttons.

**Cancelling frees the slot.** The unique index ignores cancelled bookings, so the slot can be booked again.

**Validation on both sides.** The app checks the form for quick feedback. The API checks everything again, because a server must not trust the client. Phone numbers are stored as digits only, so `012-345 6789` and `0123456789` find the same bookings.

## Assumptions

- The clinic is open 09:00–17:00 every day (Malaysia time). Slots run back to back, and each slot is as long as the service, e.g. 30 minutes for General Consultation.
- Each doctor offers one service. The appointment stores the doctor's ID so the database can enforce "one booking per doctor per time".
- Revenue = (Confirmed + Completed bookings) × the service's current price. Confirmed bookings make it a *projected* figure.
- As the brief describes, patients find their bookings with a phone number or reference code, without logging in. The admin view also has no login, to keep the demo simple.

## Possible improvements

- Verify the phone number with a one-time code before showing or changing bookings, and add staff login for the admin view.
- Store the price on each appointment, so later price changes don't alter past revenue.
- Lunch breaks, public holidays, and doctors with several services of different lengths (this would need an overlap check, not only an exact start-time match).
- Automated tests for the booking rules.

## Project structure

```
ClinicApi/                 .NET Web API
  Controllers/             Services, Appointments, Reports endpoints
  Data/ClinicDbContext.cs  Database tables, double-booking index, sample data
  Dtos/                    Shapes of the data the API sends and receives
  Helpers/                 Opening hours and slot rules
  Models/                  Doctor, ClinicService, Appointment
  Migrations/              Database schema history
clinic_app/                Flutter app
  lib/api.dart             All calls to the API, with error handling
  lib/models.dart          Dart classes for the API's JSON
  lib/slot_picker.dart     Date + free-slot picker (used for booking and rescheduling)
  lib/screens/             Services, Book, My Bookings, Reschedule, Clinic Admin
  lib/widgets.dart         Loading, empty and error states, status chip
```
