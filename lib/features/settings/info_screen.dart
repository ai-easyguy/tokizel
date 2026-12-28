import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';

/// Plain text page (privacy policy, unofficial-app notice). Works offline.
class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key, required this.title, required this.body, this.url});
  final String title;
  final String body;
  final String? url;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (url != null)
            IconButton(
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () => launchUrl(Uri.parse(url!), mode: LaunchMode.externalApplication),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [Text(body, style: TextStyle(fontSize: 15, height: 1.6, color: c.text))],
      ),
    );
  }
}
