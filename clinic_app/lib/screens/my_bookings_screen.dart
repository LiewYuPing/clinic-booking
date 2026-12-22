// Tab 2: look up bookings by phone number or reference code,
// then reschedule or cancel a Confirmed booking.

import 'package:flutter/material.dart';

import '../api.dart';
import '../format.dart';
import '../models.dart';
import '../widgets.dart';
import 'reschedule_screen.dart';

enum _LookupBy { phone, reference }

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  final _search = TextEditingController();
  _LookupBy _lookupBy = _LookupBy.phone;
  Future<List<Appointment>>? _results; // null until the first search

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _runSearch() {
    final text = _search.text.trim();
    if (text.isEmpty) {
      showMessage(
        context,
        _lookupBy == _LookupBy.phone
            ? 'Please enter your phone number.'
            : 'Please enter your booking reference.',
        isError: true,
      );
      return;
    }
    setState(() {
      _results = _lookupBy == _LookupBy.phone
          ? Api.findBookings(phone: text)
          : Api.findBookings(reference: text);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<_LookupBy>(
              segments: const [
                ButtonSegment(
                  value: _LookupBy.phone,
                  icon: Icon(Icons.phone),
                  label: Text('Phone number'),
                ),
                ButtonSegment(
                  value: _LookupBy.reference,
                  icon: Icon(Icons.confirmation_number_outlined),
                  label: Text('Booking reference'),
                ),
              ],
              selected: {_lookupBy},
              onSelectionChanged: (selection) => setState(() => _lookupBy = selection.first),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              decoration: InputDecoration(
                labelText: _lookupBy == _LookupBy.phone
                    ? 'Phone number'
                    : 'Booking reference (e.g. CLN-7KQ2XM)',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  onPressed: _runSearch,
                  icon: const Icon(Icons.search),
                ),
              ),
              onSubmitted: (_) => _runSearch(),
            ),
            const SizedBox(height: 16),
            _buildResults(),
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    final results = _results;
    if (results == null) {
      return const EmptyView(
        icon: Icons.search,
        message: 'Look up your bookings with your phone number or booking reference.',
      );
    }
    return FutureBuilder<List<Appointment>>(
      future: results,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView(message: '${snapshot.error}', onRetry: _runSearch);
        }
        final bookings = snapshot.data!;
        if (bookings.isEmpty) {
          return const EmptyView(
            icon: Icons.event_busy,
            message: 'No bookings found. Please check the phone number or reference.',
          );
        }
        return Column(
          children: [
            for (final booking in bookings)
              BookingCard(appointment: booking, onChanged: _runSearch),
          ],
        );
      },
    );
  }
}

class BookingCard extends StatelessWidget {
  const BookingCard({super.key, required this.appointment, required this.onChanged});

  final Appointment appointment;
  final VoidCallback onChanged; // refreshes the list after a change

  Future<void> _reschedule(BuildContext context) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (context) => RescheduleScreen(appointment: appointment)),
    );
    if (changed == true) onChanged();
  }

  Future<void> _cancel(BuildContext context) async {
    final a = appointment;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: Text("${a.serviceName} on ${prettyApiDate(a.date)} at ${shortTime(a.startTime)}. "
            "This can't be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep booking'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Yes, cancel'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await Api.cancel(a.referenceCode);
      if (!context.mounted) return;
      showMessage(context, 'Booking cancelled.');
      onChanged();
    } on ApiException catch (e) {
      if (!context.mounted) return;
      showMessage(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(a.serviceName, style: textTheme.titleMedium)),
                StatusChip(a.status),
              ],
            ),
            const SizedBox(height: 4),
            Text('${prettyApiDate(a.date)}, ${shortTime(a.startTime)} – ${shortTime(a.endTime)}'),
            Text('${a.doctorName} · ${a.department}'),
            Text('Patient: ${a.patientName}'),
            Text('Reference: ${a.referenceCode}', style: textTheme.bodySmall),
            const SizedBox(height: 8),
            if (a.canChange)
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _reschedule(context),
                    icon: const Icon(Icons.edit_calendar),
                    label: const Text('Reschedule'),
                  ),
                  TextButton.icon(
                    onPressed: () => _cancel(context),
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Cancel booking'),
                  ),
                ],
              )
            else
              Text(
                'This booking is ${a.status.toLowerCase()} and can no longer be changed.',
                style: textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}
