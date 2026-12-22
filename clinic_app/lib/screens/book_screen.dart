// Booking: choose a date and slot, fill in the patient's details, confirm.

import 'package:flutter/material.dart';

import '../api.dart';
import '../format.dart';
import '../models.dart';
import '../slot_picker.dart';
import '../validators.dart';
import '../widgets.dart';

class BookScreen extends StatefulWidget {
  const BookScreen({super.key, required this.service});

  final Service service;

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen> {
  final _formKey = GlobalKey<FormState>();
  final _slotPickerKey = GlobalKey<SlotPickerState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _emailOrIc = TextEditingController();
  final _notes = TextEditingController();

  DateTime? _date; // set by the SlotPicker
  Slot? _slot;
  bool _submitting = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _emailOrIc.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final date = _date;
    final slot = _slot;
    if (date == null || slot == null) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      final appointment = await Api.book(
        serviceId: widget.service.id,
        date: date,
        startTime: slot.startTime,
        patientName: _name.text.trim(),
        phoneNumber: _phone.text.trim(),
        emailOrIc: _emailOrIc.text.trim(),
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => BookingConfirmedDialog(appointment: appointment),
      );
      if (!mounted) return;
      Navigator.of(context).pop(); // back to the services list
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isSlotTaken) {
        // Someone else booked it first: explain, then show the fresh list of slots
        await showSlotTakenDialog(context, e.message);
        _slotPickerKey.currentState?.reload();
      } else {
        showMessage(context, e.message, isError: true);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final slot = _slot;

    return Scaffold(
      appBar: AppBar(title: Text('Book ${service.name}')),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.local_hospital_outlined),
                title: Text(service.name),
                subtitle: Text('${service.doctorName} · ${service.department}\n'
                    '${service.durationMinutes} min · ${money(service.price)}'),
                isThreeLine: true,
              ),
            ),
            const SizedBox(height: 16),
            SlotPicker(
              key: _slotPickerKey,
              serviceId: service.id,
              onChanged: (newDate, newSlot) => setState(() {
                _date = newDate;
                _slot = newSlot;
              }),
            ),
            const SizedBox(height: 24),
            Text('3. Your details', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'Full name',
                      border: OutlineInputBorder(),
                    ),
                    textInputAction: TextInputAction.next,
                    validator: validateName,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone number',
                      hintText: 'e.g. 012-345 6789',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    validator: validatePhone,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailOrIc,
                    decoration: const InputDecoration(
                      labelText: 'Email or IC number',
                      hintText: 'e.g. ali@example.com or 900101-14-5678',
                      border: OutlineInputBorder(),
                    ),
                    textInputAction: TextInputAction.next,
                    validator: validateEmailOrIc,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notes,
                    decoration: const InputDecoration(
                      labelText: 'Visit notes (optional)',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                    maxLength: 500,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: slot == null || _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(slot == null
                  ? 'Choose a time slot first'
                  : 'Confirm booking at ${shortTime(slot.startTime)}'),
            ),
          ],
        ),
      ),
    );
  }
}

class BookingConfirmedDialog extends StatelessWidget {
  const BookingConfirmedDialog({super.key, required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    return AlertDialog(
      icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
      title: const Text('Booking confirmed'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Your booking reference'),
          const SizedBox(height: 4),
          SelectableText(
            a.referenceCode,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text('${a.serviceName} with ${a.doctorName}', textAlign: TextAlign.center),
          Text(
            '${prettyApiDate(a.date)}, ${shortTime(a.startTime)} – ${shortTime(a.endTime)}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const Text(
            'Keep this code to view, reschedule or cancel your booking in My Bookings.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
