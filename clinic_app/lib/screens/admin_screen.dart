// Tab 3: the clinic admin summary with the two reports and CSV export.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../format.dart';
import '../models.dart';
import '../widgets.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

/// Both reports, loaded together.
class _AdminData {
  _AdminData(this.revenue, this.log);

  final List<RevenueRow> revenue;
  final List<LogRow> log;
}

class _AdminScreenState extends State<AdminScreen> {
  DateTime? _from; // null = no start limit
  DateTime? _to; // null = no end limit
  late Future<_AdminData> _data;

  @override
  void initState() {
    super.initState();
    _data = _fetch();
  }

  Future<_AdminData> _fetch() async {
    final revenue = await Api.revenueReport(_from, _to);
    final log = await Api.appointmentLog(_from, _to);
    return _AdminData(revenue, log);
  }

  void _reload() {
    setState(() {
      _data = _fetch();
    });
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final from = _from;
    final to = _to;
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: from != null && to != null ? DateTimeRange(start: from, end: to) : null,
    );
    if (range == null || !mounted) return;
    _from = range.start;
    _to = range.end;
    _reload();
  }

  void _showAllDates() {
    _from = null;
    _to = null;
    _reload();
  }

  /// Opens the CSV link in a new browser tab, which downloads the file.
  Future<void> _export(String report) async {
    final opened = await launchUrl(Api.csvUrl(report, _from, _to), webOnlyWindowName: '_blank');
    if (!mounted) return;
    if (!opened) showMessage(context, 'Could not open the CSV export.', isError: true);
  }

  Future<void> _markCompleted(LogRow row) async {
    try {
      await Api.complete(row.referenceCode);
      if (!mounted) return;
      showMessage(context, "${row.patientName}'s visit is marked as completed.");
      _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      showMessage(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final from = _from;
    final to = _to;
    final rangeLabel =
        from == null || to == null ? 'All dates' : '${prettyDate(from)} – ${prettyDate(to)}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Clinic Admin'),
        actions: [
          IconButton(tooltip: 'Refresh', onPressed: _reload, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _pickRange,
                  icon: const Icon(Icons.date_range),
                  label: Text(rangeLabel),
                ),
                if (from != null)
                  TextButton(onPressed: _showAllDates, child: const Text('Show all dates')),
              ],
            ),
            const SizedBox(height: 16),
            FutureBuilder<_AdminData>(
              future: _data,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(message: '${snapshot.error}', onRetry: _reload);
                }
                final data = snapshot.data!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _revenueCard(data.revenue),
                    const SizedBox(height: 16),
                    _logCard(data.log),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardHeader(String title, String report) {
    return Row(
      children: [
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        FilledButton.tonalIcon(
          onPressed: () => _export(report),
          icon: const Icon(Icons.download),
          label: const Text('Export CSV'),
        ),
      ],
    );
  }

  Widget _revenueCard(List<RevenueRow> rows) {
    const bold = TextStyle(fontWeight: FontWeight.bold);
    final totalBookings = rows.fold<int>(0, (sum, r) => sum + r.totalBookings);
    final totalRevenue = rows.fold<double>(0, (sum, r) => sum + r.totalRevenue);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardHeader('Bookings & projected revenue by service', 'revenue'),
            const SizedBox(height: 4),
            Text(
              'Counts Confirmed and Completed bookings. Cancelled bookings are not counted.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Service')),
                  DataColumn(label: Text('Confirmed'), numeric: true),
                  DataColumn(label: Text('Completed'), numeric: true),
                  DataColumn(label: Text('Total'), numeric: true),
                  DataColumn(label: Text('Revenue'), numeric: true),
                ],
                rows: [
                  for (final r in rows)
                    DataRow(cells: [
                      DataCell(Text(r.serviceName)),
                      DataCell(Text(r.confirmedBookings.toString())),
                      DataCell(Text(r.completedBookings.toString())),
                      DataCell(Text(r.totalBookings.toString())),
                      DataCell(Text(money(r.totalRevenue))),
                    ]),
                  DataRow(cells: [
                    const DataCell(Text('Total', style: bold)),
                    const DataCell(Text('')),
                    const DataCell(Text('')),
                    DataCell(Text(totalBookings.toString(), style: bold)),
                    DataCell(Text(money(totalRevenue), style: bold)),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _logCard(List<LogRow> rows) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardHeader('Daily appointment log', 'appointments'),
            const SizedBox(height: 8),
            if (rows.isEmpty)
              const EmptyView(icon: Icons.event_note, message: 'No appointments in this date range.')
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Time')),
                    DataColumn(label: Text('Patient')),
                    DataColumn(label: Text('Service')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Action')),
                  ],
                  rows: [
                    for (final r in rows)
                      DataRow(cells: [
                        DataCell(Text(prettyApiDate(r.date))),
                        DataCell(Text('${shortTime(r.startTime)} – ${shortTime(r.endTime)}')),
                        DataCell(Text(r.patientName)),
                        DataCell(Text(r.serviceName)),
                        DataCell(StatusChip(r.status)),
                        DataCell(r.status == 'Confirmed'
                            ? TextButton(
                                onPressed: () => _markCompleted(r),
                                child: const Text('Mark completed'),
                              )
                            : const SizedBox.shrink()),
                      ]),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
