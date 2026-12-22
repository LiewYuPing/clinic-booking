namespace ClinicApi.Helpers;

// The clinic's opening hours and time rules, kept in one place.
public static class ClinicSchedule
{
    public static readonly TimeOnly OpeningTime = new(9, 0);
    public static readonly TimeOnly ClosingTime = new(17, 0);

    // The clinic is in Malaysia, so "now" always means Malaysia time,
    // whatever time zone the server happens to run in.
    private static readonly TimeZoneInfo ClinicTimeZone =
        TimeZoneInfo.FindSystemTimeZoneById("Asia/Kuala_Lumpur");

    public static DateTime Now() =>
        TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, ClinicTimeZone);

    // Every start time a service can have in one day.
    // A 30-minute service gives 09:00, 09:30, 10:00 ... 16:30 (the last one ends at 17:00).
    public static List<TimeOnly> AllStartTimes(int durationMinutes)
    {
        var startTimes = new List<TimeOnly>();
        var length = TimeSpan.FromMinutes(durationMinutes);
        if (length <= TimeSpan.Zero) return startTimes;

        for (var start = OpeningTime.ToTimeSpan(); start + length <= ClosingTime.ToTimeSpan(); start += length)
        {
            startTimes.Add(TimeOnly.FromTimeSpan(start));
        }

        return startTimes;
    }

    // True if this slot has already started (or is over), in Malaysia time.
    public static bool IsInPast(DateOnly date, TimeOnly startTime) =>
        date.ToDateTime(startTime) <= Now();
}
