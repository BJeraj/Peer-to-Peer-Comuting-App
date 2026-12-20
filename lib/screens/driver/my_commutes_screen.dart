import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/commute.dart';
import '../../services/commute_service.dart';
import '../../widgets/snackbars.dart';
import '../../widgets/status_chip.dart';
import 'commute_detail_screen.dart';
import 'publish_commute_screen.dart';

/// "Offer a ride" tab: the commutes the current user has published.
class MyCommutesScreen extends StatefulWidget {
  const MyCommutesScreen({super.key});

  @override
  State<MyCommutesScreen> createState() => _MyCommutesScreenState();
}

class _MyCommutesScreenState extends State<MyCommutesScreen> {
  final _commuteService = CommuteService();
  late Future<List<Commute>> _future;

  @override
  void initState() {
    super.initState();
    _future = _commuteService.myCommutes();
  }

  Future<void> _refresh() async {
    final future = _commuteService.myCommutes();
    setState(() => _future = future);
    // Swallow the error here; FutureBuilder already shows it.
    await future.catchError((_) => <Commute>[]);
  }

  Future<void> _openPublish() async {
    final published = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PublishCommuteScreen()),
    );
    if (published == true) _refresh();
  }

  Future<void> _openDetail(Commute commute) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CommuteDetailScreen(commute: commute)),
    );
    if (changed == true) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Offer a ride')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openPublish,
        icon: const Icon(Icons.add),
        label: const Text('New commute'),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Commute>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _ScrollableMessage(
                icon: Icons.error_outline,
                message: readableError(snapshot.error!),
                action: OutlinedButton(
                  onPressed: _refresh,
                  child: const Text('Retry'),
                ),
              );
            }
            final commutes = snapshot.data!;
            if (commutes.isEmpty) {
              return const _ScrollableMessage(
                icon: Icons.directions_car_outlined,
                message:
                    'You haven\'t offered any rides yet.\n'
                    'Tap "New commute" to publish one.',
              );
            }
            return ListView.separated(
              // Bottom padding keeps the last card clear of the FAB.
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: commutes.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) => _CommuteCard(
                commute: commutes[i],
                onTap: () => _openDetail(commutes[i]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CommuteCard extends StatelessWidget {
  const _CommuteCard({required this.commute, required this.onTap});

  final Commute commute;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      DateFormat('EEE d MMM yyyy, HH:mm')
                          .format(commute.departureTime),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  StatusChip(status: commute.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${commute.originAddress} → ${commute.destAddress}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '${commute.seatsAvailable} '
                '${commute.seatsAvailable == 1 ? 'seat' : 'seats'} left',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Empty/error message that still allows pull-to-refresh, which needs a
/// scrollable child.
class _ScrollableMessage extends StatelessWidget {
  const _ScrollableMessage({
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 48),
                  const SizedBox(height: 12),
                  Text(message, textAlign: TextAlign.center),
                  if (action != null) ...[const SizedBox(height: 12), action!],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
