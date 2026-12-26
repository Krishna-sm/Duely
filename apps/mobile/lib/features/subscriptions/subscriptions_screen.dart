import 'package:material_ui/material_ui.dart';

class SubscriptionsScreen extends StatelessWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Subscriptions')),
    body: const Center(child: Text('No subscriptions yet')),
  );
}
