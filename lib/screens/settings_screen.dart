import 'package:flutter/material.dart';
import 'account_settings_screen.dart';
import 'privacy_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Paramètres"),
        backgroundColor: Colors.deepOrange,
      ),
      body: ListView(
        children: [
          const SizedBox(height: 10),
          _buildSettingsTile(
            context,
            icon: Icons.person,
            title: "Compte",
            subtitle: "Mot de passe, déconnexion, suppression",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AccountSettingsScreen(),
                ),
              );
            },
          ),
          const Divider(),
          _buildSettingsTile(
            context,
            icon: Icons.lock,
            title: "Confidentialité",
            subtitle: "Contrôlez qui voit vos informations",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PrivacySettingsScreen(),
                ),
              );
            },
          ),
          const Divider(),
          _buildSettingsTile(
            context,
            icon: Icons.info,
            title: "À propos",
            subtitle: "Version 1.0.0",
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: "BurkiArena",
                applicationVersion: "1.0.0",
                applicationIcon: const Icon(Icons.sports_soccer, size: 48),
                children: [
                  const Text("Application de réseau social pour sportifs"),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String subtitle,
        required VoidCallback onTap,
      }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.deepOrange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: Colors.deepOrange),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }
}