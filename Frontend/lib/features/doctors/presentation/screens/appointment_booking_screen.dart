import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../domain/models/doctor.dart';
import '../../domain/models/appointment.dart';
import '../../data/repositories/appointment_repository.dart';
import '../../data/repositories/doctor_repository.dart';

/// Appointment booking screen with calendar and time slots
class AppointmentBookingScreen extends StatefulWidget {
  const AppointmentBookingScreen({required this.doctorId, super.key});

  final String doctorId;

  @override
  State<AppointmentBookingScreen> createState() =>
      _AppointmentBookingScreenState();
}

class _AppointmentBookingScreenState extends State<AppointmentBookingScreen> {
  final _doctorRepository = DoctorRepository();
  final _appointmentRepository = AppointmentRepository();
  final _symptomsController = TextEditingController();

  Doctor? _doctor;
  int? _creditBalancePaisa;
  DateTime _selectedDate = DateTime.now();
  TimeSlot? _selectedSlot;
  List<TimeSlot> _availableSlots = [];
  AppointmentType _selectedType = AppointmentType.video;
  bool _isLoading = true;
  bool _isLoadingSlots = false;
  bool _isBooking = false;
  bool _isTopUpProcessing = false;
  String? _topUpAttemptReference;
  String? _topUpCheckoutUrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _symptomsController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        _doctorRepository.getDoctor(widget.doctorId),
        _doctorRepository.getAvailableSlots(widget.doctorId, _selectedDate),
        _appointmentRepository.getCreditBalancePaisa(),
      ]);
      final doctor = results[0] as Doctor;
      final slots = results[1] as List<TimeSlot>;
      final creditBalancePaisa = results[2] as int;
      if (!mounted) return;
      setState(() {
        _doctor = doctor;
        _availableSlots = slots;
        _creditBalancePaisa = creditBalancePaisa;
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

  Future<void> _addCreditWithEsewa() async {
    setState(() => _isTopUpProcessing = true);
    try {
      final orderId = await _appointmentRepository.createCreditTopUpOrder();
      final checkout = await _appointmentRepository
          .initiateCreditTopUpCheckout(orderId);
      final checkoutUri = Uri.tryParse(checkout.checkoutUrl);
      if (checkoutUri == null || !checkoutUri.hasScheme) {
        throw const FormatException('The eSewa checkout URL is invalid.');
      }
      if (!mounted) return;
      setState(() {
        _topUpAttemptReference = checkout.attemptReference;
        _topUpCheckoutUrl = checkout.checkoutUrl;
      });
      final launched = await launchUrl(
        checkoutUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw StateError('Could not open the eSewa test checkout.');
      }
    } catch (error) {
      if (mounted) await _showCreditPaymentError(error.toString());
    } finally {
      if (mounted) setState(() => _isTopUpProcessing = false);
    }
  }

  Future<void> _reopenEsewaCheckout() async {
    final checkoutUrl = _topUpCheckoutUrl;
    if (checkoutUrl == null) return;
    final launched = await launchUrl(
      Uri.parse(checkoutUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!launched && mounted) {
      await _showCreditPaymentError('Could not open the eSewa test checkout.');
    }
  }

  Future<void> _verifyCreditTopUp() async {
    final reference = _topUpAttemptReference;
    if (reference == null) return;
    setState(() => _isTopUpProcessing = true);
    try {
      final verified = await _appointmentRepository.verifyCreditTopUp(reference);
      if (!verified) {
        throw StateError('eSewa has not confirmed this payment yet.');
      }
      final balance = await _appointmentRepository.getCreditBalancePaisa();
      if (!mounted) return;
      setState(() {
        _creditBalancePaisa = balance;
        _topUpAttemptReference = null;
        _topUpCheckoutUrl = null;
      });
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.check_circle_outline),
          title: const Text('Credit Added'),
          content: const Text(
            'Rs 5,000 appointment credit was added after eSewa verified the payment.',
            textAlign: TextAlign.center,
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) await _showCreditPaymentError(error.toString());
    } finally {
      if (mounted) setState(() => _isTopUpProcessing = false);
    }
  }

  Future<void> _showCreditPaymentError(String message) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.error_outline,
          color: Theme.of(dialogContext).colorScheme.error,
        ),
        title: const Text('eSewa Payment Not Verified'),
        content: Text(message, textAlign: TextAlign.center),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _loadSlots(DateTime date) async {
    setState(() {
      _isLoadingSlots = true;
      _error = null;
      _selectedDate = date;
      _selectedSlot = null;
    });
    try {
      final slots = await _doctorRepository.getAvailableSlots(
        widget.doctorId,
        date,
      );
      if (!mounted) return;
      setState(() {
        _availableSlots = slots;
        _isLoadingSlots = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _availableSlots = [];
        _isLoadingSlots = false;
      });
    }
  }

  Future<void> _bookAppointment() async {
    if (_selectedSlot == null) return;

    setState(() => _isBooking = true);

    try {
      final appointment = await _appointmentRepository.bookAppointment(
        slotId: _selectedSlot!.id,
        type: _selectedType,
        symptoms: _symptomsController.text.isEmpty
            ? null
            : _symptomsController.text,
      );

      if (!mounted) return;

      // Navigate to confirmation
      context.go(
        '/appointments/${appointment.id}/confirmed',
        extra: appointment,
      );
    } catch (error) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: Icon(
              Icons.error_outline,
              color: Theme.of(dialogContext).colorScheme.error,
            ),
            title: const Text('Unable to Book Appointment'),
            content: Text(error.toString(), textAlign: TextAlign.center),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBooking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Book Appointment')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null && _doctor == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Book Appointment')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Unable to load booking data: $_error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(onPressed: _loadData, child: const Text('Retry')),
              ],
            ),
          ),
        ),
      );
    }
    if (_doctor == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Book Appointment')),
        body: const Center(child: Text('Doctor not found')),
      );
    }

    final doctor = _doctor!;

    return Scaffold(
      appBar: AppBar(title: const Text('Book Appointment')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Doctor info
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: colorScheme.primaryContainer,
                            backgroundImage: doctor.photoUrl == null
                                ? null
                                : NetworkImage(doctor.photoUrl!),
                            child: doctor.photoUrl == null
                                ? Text(
                                    _initials(doctor.name),
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(color: colorScheme.primary),
                                  )
                                : null,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doctor.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  doctor.specialtyText,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            doctor.feeText,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.account_balance_wallet_outlined,
                        color: colorScheme.primary,
                      ),
                      title: const Text('Appointment credit'),
                      subtitle: const Text(
                        'Non-withdrawable; used when plan consultations run out',
                      ),
                      trailing: Text(
                        'Rs ${(_creditBalancePaisa ?? 0) ~/ 100}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  if ((_creditBalancePaisa ?? 0) <
                      doctor.consultationFee * 100) ...[
                    const SizedBox(height: AppSpacing.sm),
                    if (_topUpAttemptReference == null)
                      OutlinedButton.icon(
                        onPressed: _isTopUpProcessing
                            ? null
                            : _addCreditWithEsewa,
                        icon: const Icon(Icons.account_balance_wallet_outlined),
                        label: const Text('Add Rs 5,000 via eSewa test'),
                      )
                    else ...[
                      const Text(
                        'Complete payment in eSewa, return here, then verify.',
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: _isTopUpProcessing
                            ? null
                            : _reopenEsewaCheckout,
                        child: const Text('Open eSewa checkout again'),
                      ),
                      FilledButton.tonal(
                        onPressed: _isTopUpProcessing
                            ? null
                            : _verifyCreditTopUp,
                        child: _isTopUpProcessing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Verify eSewa payment'),
                      ),
                    ],
                  ],
                  const SizedBox(height: AppSpacing.lg),

                  // Appointment Type
                  Text(
                    'Appointment Type',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _AppointmentTypeCard(
                          type: AppointmentType.video,
                          isSelected: _selectedType == AppointmentType.video,
                          onTap: () => setState(
                            () => _selectedType = AppointmentType.video,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _AppointmentTypeCard(
                          type: AppointmentType.inPerson,
                          isSelected: _selectedType == AppointmentType.inPerson,
                          onTap: () => setState(
                            () => _selectedType = AppointmentType.inPerson,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Date Selection
                  Text(
                    'Select Date',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 80,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 7,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final date = DateTime.now().add(Duration(days: index));
                        final isSelected =
                            _selectedDate.year == date.year &&
                            _selectedDate.month == date.month &&
                            _selectedDate.day == date.day;

                        return _DateCard(
                          date: date,
                          isSelected: isSelected,
                          onTap: () => _loadSlots(date),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Time Slots
                  Text(
                    'Available Time Slots',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(
                        'Unable to load slots: $_error',
                        style: TextStyle(color: colorScheme.error),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else if (_isLoadingSlots)
                    const Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_availableSlots.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        'No available slots for this date',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: _availableSlots.map((slot) {
                        return _TimeSlotChip(
                          slot: slot,
                          isSelected: _selectedSlot?.id == slot.id,
                          onTap: slot.isAvailable
                              ? () => setState(() => _selectedSlot = slot)
                              : null,
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: AppSpacing.lg),

                  // Symptoms/Notes
                  Text(
                    'Reason for Visit (Optional)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _symptomsController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Describe your symptoms or concerns...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.medium),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom CTA
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_selectedSlot != null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Consultation fee:',
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          doctor.feeText,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  PrimaryButton(
                    label: 'Confirm Booking',
                    onPressed:
                        _selectedSlot == null ||
                            _selectedSlot!.id.isEmpty ||
                                _isBooking ||
                                _isTopUpProcessing
                        ? null
                        : _bookAppointment,
                    isLoading: _isBooking,
                    isFullWidth: true,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final words = name.replaceFirst(RegExp(r'^Dr\.?\s*'), '').split(' ');
    if (words.isEmpty || words.first.isEmpty) return '?';
    return words.first[0].toUpperCase();
  }
}

/// Appointment type card
class _AppointmentTypeCard extends StatelessWidget {
  const _AppointmentTypeCard({
    required this.type,
    required this.isSelected,
    required this.onTap,
  });

  final AppointmentType type;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primaryContainer
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.medium),
          border: Border.all(
            color: isSelected ? colorScheme.primary : colorScheme.outline,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              type == AppointmentType.video
                  ? Icons.videocam
                  : Icons.location_on,
              color: isSelected ? colorScheme.primary : colorScheme.onSurface,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              type.displayName.split(' ').first,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Date selection card
class _DateCard extends StatelessWidget {
  const _DateCard({
    required this.date,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime date;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dayName = dayNames[(date.weekday - 1) % 7];

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 60,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.primary : colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.medium),
          border: Border.all(
            color: isSelected ? colorScheme.primary : colorScheme.outline,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              dayName,
              style: theme.textTheme.bodySmall?.copyWith(
                color: isSelected
                    ? colorScheme.onPrimary
                    : colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${date.day}',
              style: theme.textTheme.titleLarge?.copyWith(
                color: isSelected
                    ? colorScheme.onPrimary
                    : colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Time slot chip
class _TimeSlotChip extends StatelessWidget {
  const _TimeSlotChip({
    required this.slot,
    required this.isSelected,
    required this.onTap,
  });

  final TimeSlot slot;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: !slot.isAvailable
              ? colorScheme.surfaceContainerHighest
              : isSelected
              ? colorScheme.primary
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.medium),
          border: Border.all(
            color: !slot.isAvailable
                ? colorScheme.outline.withValues(alpha: 0.3)
                : isSelected
                ? colorScheme.primary
                : colorScheme.outline,
          ),
        ),
        child: Text(
          slot.timeRange.split(' - ').first,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: !slot.isAvailable
                ? colorScheme.onSurfaceVariant
                : isSelected
                ? colorScheme.onPrimary
                : colorScheme.onSurface,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            decoration: !slot.isAvailable ? TextDecoration.lineThrough : null,
          ),
        ),
      ),
    );
  }
}
