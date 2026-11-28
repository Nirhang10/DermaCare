import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/cards/standard_card.dart';
import '../../data/repositories/appointment_repository.dart';
import '../../data/repositories/doctor_repository.dart';
import '../../domain/models/appointment.dart';

class AppointmentDetailScreen extends StatefulWidget {
  const AppointmentDetailScreen({
    required this.appointmentId,
    this.appointment,
    super.key,
  });

  final String appointmentId;
  final Appointment? appointment;

  @override
  State<AppointmentDetailScreen> createState() =>
      _AppointmentDetailScreenState();
}

class _AppointmentDetailScreenState extends State<AppointmentDetailScreen> {
  final _repository = AppointmentRepository();
  final _doctorRepository = DoctorRepository();
  Appointment? _appointment;
  bool _isLoading = true;
  bool _isProcessing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final appointment = await _repository.getAppointment(widget.appointmentId);
      if (!mounted) return;
      setState(() {
        _appointment = appointment;
        _error = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _cancel() async {
    final reasonController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel appointment?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('This appointment slot will be released.'),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason',
                hintText: 'Optional',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Appointment'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel Appointment'),
          ),
        ],
      ),
    );
    if (confirm != true) {
      reasonController.dispose();
      return;
    }
    final reason = reasonController.text.trim();
    reasonController.dispose();
    setState(() => _isProcessing = true);
    try {
      await _repository.cancelAppointment(
        widget.appointmentId,
        reason: reason.isEmpty ? 'Cancelled by patient' : reason,
      );
      await _load();
    } catch (error) {
      _showError('Unable to cancel appointment: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _reschedule() async {
    final today = DateTime.now();
    final earliest = DateTime(today.year, today.month, today.day);
    final appointmentDate = _appointment?.dateTime ?? earliest;
    final initial = appointmentDate.isBefore(earliest)
        ? earliest
        : appointmentDate;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: earliest,
      lastDate: earliest.add(const Duration(days: 180)),
    );
    if (date == null || !mounted) return;
    setState(() => _isProcessing = true);
    try {
      final slots = await _doctorRepository.getAvailableSlots(
        _appointment!.doctorId,
        date,
      );
      if (!mounted) return;
      final selectedSlot = await showDialog<TimeSlot>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Choose a new time'),
          content: slots
                  .where((slot) => slot.isAvailable && slot.id.isNotEmpty)
                  .isEmpty
              ? const Text('No available slots for this date.')
              : SizedBox(
                  width: double.maxFinite,
                  child: ListView(
                    shrinkWrap: true,
                    children: slots
                        .where((slot) => slot.isAvailable && slot.id.isNotEmpty)
                        .map(
                          (slot) => ListTile(
                            title: Text(slot.timeRange),
                            onTap: () => Navigator.pop(dialogContext, slot),
                          ),
                        )
                        .toList(),
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      if (selectedSlot == null) return;
      await _repository.rescheduleAppointment(
        widget.appointmentId,
        newSlotId: selectedSlot.id,
      );
      await _load();
    } catch (error) {
      _showError('Unable to reschedule appointment: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Appointment')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Unable to load appointment: $_error', textAlign: TextAlign.center),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              ),
            )
          : _appointment == null
          ? const Center(child: Text('Appointment not found'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StandardCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _appointment!.doctor?.name ?? 'Unknown Doctor',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _appointment!.doctor?.specialtyText ?? '',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const Divider(height: AppSpacing.lg),
                        _DetailRow(
                          icon: Icons.calendar_today,
                          label: _appointment!.dateText,
                        ),
                        _DetailRow(
                          icon: Icons.access_time,
                          label: _appointment!.timeText,
                        ),
                        _DetailRow(
                          icon: _appointment!.type == AppointmentType.video
                              ? Icons.videocam
                              : Icons.location_on,
                          label: _appointment!.type.displayName,
                        ),
                        _DetailRow(
                          icon: Icons.info_outline,
                          label: _appointment!.status.displayName,
                        ),
                      ],
                    ),
                  ),
                  if (_appointment!.symptoms != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    StandardCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Symptoms', style: theme.textTheme.titleMedium),
                          const SizedBox(height: AppSpacing.sm),
                          Text(_appointment!.symptoms!),
                        ],
                      ),
                    ),
                  ],
                  if (_appointment!.notes != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    StandardCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Doctor Notes',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(_appointment!.notes!),
                        ],
                      ),
                    ),
                  ],
                  if (!_appointment!.isPast &&
                      _appointment!.status != AppointmentStatus.cancelled) ...[
                    const SizedBox(height: AppSpacing.xl),
                    OutlinedButton(
                      onPressed: _isProcessing ? null : _reschedule,
                      child: const Text('Reschedule'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.error,
                      ),
                      onPressed: _isProcessing ? null : _cancel,
                      child: const Text('Cancel Appointment'),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(label)),
        ],
      ),
    );
  }
}
