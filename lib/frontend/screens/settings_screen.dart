import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app_colors.dart';
import '../../providers/theme_provider.dart';
import '../widgets/translated_text.dart';
import '../utils/responsive.dart';
import 'package:provider/provider.dart' as provider;
import '../../backend/services/translation_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _notifications = true;
  bool _locationAccess = true;

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final translationService = provider.Provider.of<TranslationService>(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const TranslatedText(
          'Settings',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(30),
          ),
        ),
      ),
      body: ListView(
        padding: Responsive.padding(context),
        children: [
          const _SectionHeader(title: 'General'),
          _SwitchTile(
            title: 'Dark Mode',
            icon: Icons.dark_mode_outlined,
            value: isDark,
            onChanged: (val) => ref.read(themeProvider.notifier).toggleTheme(),
          ),
          ListTile(
            leading: const Icon(Icons.language, color: AppColors.accent),
            title: const TranslatedText('Language'),
            trailing: DropdownButton<String>(
              value: translationService.currentCode,
              underline: const SizedBox(),
              items: translationService.allLanguages
                  .map((l) => DropdownMenuItem(
                      value: l['code'], 
                      child: Text('${l['flag']} ${l['native']}')))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  final selectedLang = translationService.allLanguages.firstWhere((l) => l['code'] == val);
                  translationService.changeLanguage(selectedLang['name']!, selectedLang['code']!);
                }
              },
            ),
          ),
          const SizedBox(height: 16),
          const _SectionHeader(title: 'Permissions'),
          _SwitchTile(
            title: 'Notifications',
            icon: Icons.notifications_none,
            value: _notifications,
            onChanged: (val) => setState(() => _notifications = val),
          ),
          _SwitchTile(
            title: 'Location Access',
            icon: Icons.location_on_outlined,
            value: _locationAccess,
            onChanged: (val) => setState(() => _locationAccess = val),
          ),
          const SizedBox(height: 16),
          const _SectionHeader(title: 'Advanced'),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppColors.error),
            title: const TranslatedText('Clear Cache', style: TextStyle(color: AppColors.error)),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: TranslatedText('Cache cleared successfully')),
              );
            },
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                TranslatedText(
                  'Zaroorat App',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: Responsive.fontSize(context, 16)),
                ),
                const SizedBox(height: 4),
                Text('Version: 1.0.0', style: TextStyle(color: AppColors.textSecondary, fontSize: Responsive.fontSize(context, 12))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: TranslatedText(
        title.toUpperCase(),
        style: TextStyle(
          color: AppColors.accent,
          fontWeight: FontWeight.bold,
          fontSize: Responsive.fontSize(context, 12),
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.title,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.accent),
      title: TranslatedText(title, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: Responsive.fontSize(context, 14))),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeTrackColor: AppColors.accent,
        activeThumbColor: Colors.white,
      ),
    );
  }
}
