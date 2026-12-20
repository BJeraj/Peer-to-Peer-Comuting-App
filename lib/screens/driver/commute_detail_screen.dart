import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/commute.dart';
import '../../services/commute_service.dart';
import '../../widgets/route_map.dart';
import '../../widgets/snackbars.dart';
import '../../widgets/status_chip.dart';

/// Driver's view of one of their commutes. Pops with `true` if the commute
/// was changed, so the list refreshes.
class CommuteDetailScreen extends StatefulWidget {
  const CommuteDetailScreen({super.key, required this.commute});

  final Commute commute;

  @override
  State<CommuteDetailScreen> createState() => _CommuteDetailScreenState();
}

class _CommuteDetailScreenState extends State<CommuteDetailScreen> {
  final _commuteService = CommuteService();
  late Commute _commute = widget.commute;
  bool _cancelling = false;

  Future<void> _confirmCancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel commute?'),
        content: const Text(
          'Passengers will no longer be able to find or join this ride.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cancel commute'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cancelling = true);
    try {
      final updated = await _commuteService.cancel(_commute.id);
      if (!mounted) return;
      showInfoSnackBar(context, 'Commute cancelled');
      setState(() => _commute = updated);
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _commute;
    final theme = Theme.of(context);
    final distanceM = c.totalDistanceM ?? c.baseDistanceM;

    return PopScope(
      canPop: false,
      // Always report whether the commute changed, including via the
      // system back gesture.
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(c.status != widget.commute.status);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Commute')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 260,
                child: RouteMap(
                  origin: c.origin,
                  destination: c.destination,
                  routePoints: c.routePoints,
                  center: c.origin,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormat('EEEE d MMMM yyyy, HH:mm')
                        .format(c.departureTime),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                StatusChip(status: c.status),
              ],
            ),
            const SizedBox(height: 8),
            _InfoRow(icon: Icons.trip_origin, text: c.originAddress),
            _InfoRow(icon: Icons.flag_outlined, text: c.destAddress),
            if (distanceM != null)
              _InfoRow(
                icon: Icons.route,
                text: '${(distanceM / 1000).toStringAsFixed(1)} km',
              ),
            _InfoRow(
              icon: Icons.event_seat_outlined,
              text: '${c.seatsAvailable} seats left',
            ),
            _InfoRow(
              icon: Icons.euro,
              text: '€${c.ratePerKm.toStringAsFixed(2)} per km',
            ),
            const Divider(height: 32),
            Text('Ride requests', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            // Placeholder until Plan 4 adds accepting/declining requests.
            Text(
              'Requests from passengers will appear here.',
              style: theme.textTheme.bodySmall,
            ),
            if (c.isActive) ...[
              const SizedBox(height: 32),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
                onPressed: _cancelling ? null : _confirmCancel,
                icon: _cancelling
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cancel_outlined),
                label: const Text('Cancel commute'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
