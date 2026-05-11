import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../models/user.dart';
import '../database/supabase_helper.dart';

class FriendRequestsScreen extends StatefulWidget {
  const FriendRequestsScreen({super.key});

  @override
  State<FriendRequestsScreen> createState() => _FriendRequestsScreenState();
}

class _FriendRequestsScreenState extends State<FriendRequestsScreen> {
  final SupabaseHelper _supabaseHelper = SupabaseHelper();
  List<Map<String, dynamic>> receivedRequests = [];
  List<Map<String, dynamic>> sentRequests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.currentUser?.id == null) return;

    setState(() => _isLoading = true);
    final received = await _supabaseHelper
        .getPendingRequests(userProvider.currentUser!.id!);
    final sent =
    await _supabaseHelper.getSentRequests(userProvider.currentUser!.id!);
    setState(() {
      receivedRequests = received;
      sentRequests = sent;
      _isLoading = false;
    });
  }

  ImageProvider? _getImageProvider(String? path) {
    if (path == null) return null;
    if (path.startsWith('http')) return NetworkImage(path);
    final file = File(path);
    if (file.existsSync()) return FileImage(file);
    return null;
  }

  Future<void> _acceptRequest(String requestId) async {
    await _supabaseHelper.acceptFriendRequest(requestId);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Demande acceptée ✅")));
    _loadRequests();
  }

  Future<void> _rejectRequest(String requestId) async {
    await _supabaseHelper.rejectFriendRequest(requestId);
    await _supabaseHelper.deleteFriendRequest(requestId);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Demande refusée")));
    _loadRequests();
  }

  Future<void> _cancelRequest(String requestId) async {
    await _supabaseHelper.deleteFriendRequest(requestId);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Demande annulée")));
    _loadRequests();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Demandes d'amitié"),
          backgroundColor: Colors.deepOrange,
          bottom: const TabBar(tabs: [
            Tab(text: "Reçues", icon: Icon(Icons.inbox)),
            Tab(text: "Envoyées", icon: Icon(Icons.send)),
          ]),
          actions: [
            IconButton(
                icon: const Icon(Icons.refresh), onPressed: _loadRequests)
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
            children: [_buildReceivedTab(), _buildSentTab()]),
      ),
    );
  }

  Widget _buildReceivedTab() {
    if (receivedRequests.isEmpty) {
      return const Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.inbox_outlined, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text("Aucune demande reçue"),
          ]));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: receivedRequests.length,
      itemBuilder: (context, index) {
        final request = receivedRequests[index];
        final requestId = request['id']?.toString() ?? '';
        final sender = request['sender'] != null
            ? AppUser.fromMap(request['sender'])
            : null;
        if (sender == null) return const SizedBox();

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundImage: _getImageProvider(sender.profileImagePath),
              child: sender.profileImagePath == null
                  ? const Icon(Icons.person)
                  : null,
            ),
            title: Text("${sender.firstName} ${sender.lastName}",
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text("Sport: ${sender.sport}"),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                    icon: const Icon(Icons.check_circle, color: Colors.green),
                    onPressed: () => _acceptRequest(requestId)),
                IconButton(
                    icon: const Icon(Icons.cancel, color: Colors.red),
                    onPressed: () => _rejectRequest(requestId)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSentTab() {
    if (sentRequests.isEmpty) {
      return const Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.send_outlined, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text("Aucune demande envoyée"),
          ]));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sentRequests.length,
      itemBuilder: (context, index) {
        final request = sentRequests[index];
        final requestId = request['id']?.toString() ?? '';
        final receiver = request['receiver'] != null
            ? AppUser.fromMap(request['receiver'])
            : null;
        if (receiver == null) return const SizedBox();

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundImage: _getImageProvider(receiver.profileImagePath),
              child: receiver.profileImagePath == null
                  ? const Icon(Icons.person)
                  : null,
            ),
            title: Text("${receiver.firstName} ${receiver.lastName}",
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text("En attente...",
                style: TextStyle(
                    color: Colors.orange, fontStyle: FontStyle.italic)),
            trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _cancelRequest(requestId)),
          ),
        );
      },
    );
  }
}
