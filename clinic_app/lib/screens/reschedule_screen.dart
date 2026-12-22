// Move a Confirmed booking to another free slot of the same service.

import 'package:flutter/material.dart';

import '../api.dart';
import '../format.dart';
import '../models.dart';
import '../slot_picker.dart';
import '../widgets.dart';

class RescheduleScreen extends StatefulWidget {
  const RescheduleScreen({super.key, required this.appointment});

  final Appointment appointment;

  @override
  State<RescheduleScreen> createState() => _RescheduleScreenState();
}

class _RescheduleScreenState extends State<RescheduleScreen> {
  final _slotPickerKey = GlobalKey<SlotPickerState>();
  DateTime? _date;
  Slot? _slot;
  bool _saving = false;

  Future<void> _save() async {
    final date = _date;
    final slot = _slot;
    if (date == null || slot == null) return;

    setState(() => _saving = true);
    try {
      await Api.reschedule(widget.appointment.referenceCode, date, slot.startTime);
      if (!mounted) return;
      showMessage(context, 'Booking moved to ${prettyDate(date)}, ${shortTime(slot.startTime)}.');
      Navigator.of(context).pop(true); // true = "something changed, refresh the list"
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isSlotTaken) {
        await showSlotTakenDialog(context, e.message);
        _slotPickerKey.currentState?.reload();
      } else {
        showMessage(context, e.message, isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.appointment;
    final slot = _slot;

    return Scaffold(
      appBar: AppBar(title: const Text('Reschedule booking')),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.event),
                title: Text('${a.serviceName} · ${a.referenceCode}'),
                subtitle: Text('Current time: ${prettyApiDate(a.date)}, '
                    '${shortTime(a.startTime)} – ${shortTime(a.endTime)}'),
              ),
            ),
            const SizedBox(height: 16),
            SlotPicker(
              key: _slotPickerKey,
              serviceId: a.serviceId,
              onChanged: (newDate, newSlot) => setState(() {
                _date = newDate;
                _slot = newSlot;
              }),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: slot == null || _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(slot == null
                  ? 'Choose a new time slot'
                  : 'Move booking to ${shortTime(slot.startTime)}'),
            ),
          ],
        ),
      ),
    );
  }
}
