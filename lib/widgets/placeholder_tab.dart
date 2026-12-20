import 'package:material_ui/material_ui.dart';

/// Stand-in for tabs whose features arrive in later milestones.
class PlaceholderTab extends StatelessWidget {
  const PlaceholderTab({super.key, required this.title, required this.plan});

  final String title;
  final int plan;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          'Coming in Plan $plan',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}
