import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../widgets/ui_3d.dart';
import 'brand_setup_screen.dart';
import 'guide_screen.dart';
import 'ideas_screen.dart';
import 'inbox_screen.dart';
import 'keys_screen.dart';
import 'login_screen.dart';
import 'reports_screen.dart';
import 'schedule_screen.dart';
import 'video_review_screen.dart';
import 'video_style_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      IdeasScreen(onQueuedVideo: () => setState(() => _index = 1)),
      const VideoReviewScreen(),
      const InboxScreen(),
      const ReportsScreen(),
      _SettingsHub(onLogout: () async {
        await ApiClient.signOut();
        if (context.mounted) {
          Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
        }
      }),
    ];

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppTheme.surfaceDark,
        indicatorColor: AppTheme.purple.withOpacity(0.35),
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome_rounded), label: 'Ideas'),
          NavigationDestination(icon: Icon(Icons.play_circle_outline), selectedIcon: Icon(Icons.play_circle_fill_rounded), label: 'Review'),
          NavigationDestination(icon: Icon(Icons.inbox_outlined), selectedIcon: Icon(Icons.inbox_rounded), label: 'Inbox'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart_rounded), label: 'Reports'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded), label: 'Setup'),
        ],
      ),
    );
  }
}

class _SettingsHub extends StatelessWidget {
  final VoidCallback onLogout;
  const _SettingsHub({required this.onLogout});

  void _open(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Brand Setup Wizard', 'Zeefest Analytics, bio, topics & contacts', Icons.storefront_rounded, const BrandSetupScreen()),
      ('My Keys Vault', 'Encrypted API keys + Green/Red status', Icons.vpn_key_rounded, const KeysScreen()),
      ('Video Style Settings', 'Faceless/Animated, Clone Voice, Language', Icons.movie_edit, const VideoStyleScreen()),
      ('Schedule Settings', 'Research, Approval & Auto Post window (PKT)', Icons.schedule_rounded, const ScheduleScreen()),
      ('In-App Setup Guide', 'Step-by-step links with copy buttons', Icons.menu_book_rounded, const GuideScreen()),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Setup & Vault')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (title, sub, icon, page) in items)
            Card3D(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppTheme.purple.withOpacity(0.35),
                  child: Icon(icon, color: Colors.white),
                ),
                title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _open(context, page),
              ),
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppTheme.red, minimumSize: const Size.fromHeight(48)),
            onPressed: onLogout,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Log Out'),
          ),
        ],
      ),
    );
  }
}
