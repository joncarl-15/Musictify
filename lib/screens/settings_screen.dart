import 'package:flutter/material.dart';
import 'package:music/providers/theme_provider.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    final List<Color> availableColors = [
      Colors.deepPurple,
      Colors.blue,
      Colors.teal,
      Colors.green,
      Colors.orange,
      Colors.red,
      Colors.pink,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text("Settings"), centerTitle: true),
      body: ListView(
        children: [
          const SizedBox(height: 16),
          _buildSectionHeader(context, "Appearance"),
          SwitchListTile(
            title: const Text("Dark Mode"),
            subtitle: const Text("Enable dark theme"),
            secondary: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              transitionBuilder: (child, animation) {
                return RotationTransition(
                  turns: child.key == const ValueKey('dark')
                      ? Tween<double>(begin: 0.75, end: 1).animate(animation)
                      : Tween<double>(begin: 0.75, end: 1).animate(animation),
                  child: ScaleTransition(scale: animation, child: child),
                );
              },
              child: themeProvider.isDarkMode
                  ? const Icon(Icons.dark_mode_rounded, key: ValueKey('dark'))
                  : const Icon(
                      Icons.light_mode_rounded,
                      key: ValueKey('light'),
                    ),
            ),
            value: themeProvider.isDarkMode,
            onChanged: (value) {
              themeProvider.toggleTheme(value);
            },
          ),

          ListTile(
            title: const Text("Theme Color"),
            subtitle: const Text("Choose your vibe"),
            leading: const Icon(Icons.palette_rounded),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: availableColors.map((color) {
                final isSelected = themeProvider.seedColor == color;
                return GestureDetector(
                  onTap: () => themeProvider.setSeedColor(color),
                  child: Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: isSelected
                          ? Border.all(
                              color: Theme.of(context).colorScheme.onSurface,
                              width: 3,
                            )
                          : null,
                    ),
                    child: isSelected
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors
                                .white, // Always white for contrast on color
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(),
          _buildSectionHeader(context, "About"),
          ListTile(
            leading: const Icon(Icons.info_rounded),
            title: const Text("About Me"),
            subtitle: const Text("Develop by Jon Carlo Marasigan :))"),
          ),
          ListTile(
            leading: const Icon(Icons.music_note_rounded),
            title: const Text("Musictify"),
            subtitle: const Text("Version 1.0.0\ncom.carl.dev"),
          ),
          const Divider(),
          _buildSectionHeader(context, "Experimental"),
          SwitchListTile(
            title: const Text("Online Mode"),
            subtitle: const Text("Enable YouTube streaming & downloading"),
            secondary: const Icon(Icons.cloud_sync_rounded),
            value: themeProvider.isOnlineMode,
            onChanged: (value) {
              themeProvider.toggleOnlineMode(value);
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
