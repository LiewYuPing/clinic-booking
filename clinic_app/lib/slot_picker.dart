// Pick a date, then one of the free time slots for a service on that date.
// Used by both the booking screen and the reschedule screen.

import 'package:flutter/material.dart';

import 'api.dart';
import 'format.dart';
import 'models.dart';
import 'widgets.dart';

class SlotPicker extends StatefulWidget {
  const SlotPicker({super.key, required this.serviceId, required this.onChanged});

  final int serviceId;

  /// Called when the date or the chosen slot changes (slot is null when none is chosen).
  final void Function(DateTime date, Slot? slot) onChanged;

  @override
  State<SlotPicker> createState() => SlotPickerState();
}

// Public (no underscore) so a screen can call reload() through a GlobalKey.
class SlotPickerState extends State<SlotPicker> {
  late DateTime _date;
  late Future<List<Slot>> _slots;
  Slot? _selected;

  @override
  void initState() {
    super.initState();
    _date = dateOnly(DateTime.now());
    _slots = Api.getSlots(widget.serviceId, _date);
  }

  /// Fetch the slots again, e.g. after someone else took the slot we picked.
  void reload() {
    setState(() {
      _selected = null;
      _slots = Api.getSlots(widget.serviceId, _date);
    });
    widget.onChanged(_date, null);
  }

  void _changeDate(DateTime date) {
    setState(() {
      _date = date;
      _selected = null;
      _slots = Api.getSlots(widget.serviceId, date);
    });
    widget.onChanged(date, null);
  }

  void _select(Slot slot) {
    setState(() => _selected = slot);
    widget.onChanged(_date, slot);
  }

  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(today) ? today : _date,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
    );
    if (picked != null && mounted) _changeDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    final isToday = _date == dateOnly(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('1. Choose a date', style: titleStyle),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton(
              tooltip: 'Previous day',
              onPressed: isToday
                  ? null
                  : () => _changeDate(DateTime(_date.year, _date.month, _date.day - 1)),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(prettyDate(_date)),
              ),
            ),
            IconButton(
              tooltip: 'Next day',
              onPressed: () => _changeDate(DateTime(_date.year, _date.month, _date.day + 1)),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('2. Choose a time', style: titleStyle),
        const SizedBox(height: 8),
        FutureBuilder<List<Slot>>(
          future: _slots,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LoadingView();
            }
            if (snapshot.hasError) {
              return ErrorView(message: '${snapshot.error}', onRetry: reload);
            }
            final slots = snapshot.data!;
            if (slots.isEmpty) {
              return const EmptyView(
                icon: Icons.event_busy,
                message: 'No free slots on this day. Please try another date.',
              );
            }
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final slot in slots)
                  ChoiceChip(
                    label: Text(shortTime(slot.startTime)),
                    selected: _selected?.startTime == slot.startTime,
                    onSelected: (_) => _select(slot),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
