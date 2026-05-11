import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../models/user.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    if (userProvider.currentUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = userProvider.currentUser!;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Confidentialité"),
        backgroundColor: Colors.deepOrange,
      ),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              "Choisissez les informations visibles sur votre profil",
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ),
          SwitchListTile(
            title: const Text("Afficher le numéro"),
            value: user.showPhoneNumber,
            activeColor: Colors.deepOrange,
            onChanged: (value) async {
              AppUser updatedUser = user;
              updatedUser.showPhoneNumber = value;
              await userProvider.updateProfile(updatedUser);
            },
          ),
          const Divider(),
          SwitchListTile(
            title: const Text("Afficher la ville"),
            value: user.showCity,
            activeColor: Colors.deepOrange,
            onChanged: (value) async {
              AppUser updatedUser = user;
              updatedUser.showCity = value;
              await userProvider.updateProfile(updatedUser);
            },
          ),
          const Divider(),
          SwitchListTile(
            title: const Text("Afficher la région"),
            value: user.showRegion,
            activeColor: Colors.deepOrange,
            onChanged: (value) async {
              AppUser updatedUser = user;
              updatedUser.showRegion = value;
              await userProvider.updateProfile(updatedUser);
            },
          ),
          const Divider(),
          SwitchListTile(
            title: const Text("Afficher la date de naissance"),
            value: user.showBirthDate,
            activeColor: Colors.deepOrange,
            onChanged: (value) async {
              AppUser updatedUser = user;
              updatedUser.showBirthDate = value;
              await userProvider.updateProfile(updatedUser);
            },
          ),
          const Divider(),
          SwitchListTile(
            title: const Text("Afficher le sport"),
            value: user.showSport,
            activeColor: Colors.deepOrange,
            onChanged: (value) async {
              AppUser updatedUser = user;
              updatedUser.showSport = value;
              await userProvider.updateProfile(updatedUser);
            },
          ),
        ],
      ),
    );
  }
}