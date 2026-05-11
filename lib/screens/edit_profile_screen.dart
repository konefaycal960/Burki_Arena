import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../models/user.dart';
import '../models/sports_list.dart';
import '../models/locations_list.dart';
import '../database/supabase_helper.dart';

class EditProfileScreen extends StatefulWidget {
  final AppUser currentUser;
  const EditProfileScreen({super.key, required this.currentUser});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final SupabaseHelper _dbHelper = SupabaseHelper();
  final ImagePicker _picker = ImagePicker();
  bool _isSaving = false;

  late TextEditingController firstNameController;
  late TextEditingController lastNameController;
  late TextEditingController phoneController;
  late TextEditingController bioController;

  String? selectedSport;
  String? selectedRegion;
  String? selectedCity;
  DateTime? selectedDate;
  String? newImagePath;

  @override
  void initState() {
    super.initState();
    firstNameController = TextEditingController(text: widget.currentUser.firstName);
    lastNameController = TextEditingController(text: widget.currentUser.lastName);
    phoneController = TextEditingController(text: widget.currentUser.phoneNumber);
    bioController = TextEditingController(text: widget.currentUser.bio ?? '');
    selectedSport = widget.currentUser.sport;
    selectedRegion = widget.currentUser.region;
    selectedCity = widget.currentUser.city;
    try {
      final parts = widget.currentUser.birthDate.split('-');
      if (parts.length == 3) {
        selectedDate = DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    phoneController.dispose();
    bioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    Navigator.pop(context);
    final XFile? picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Image.file(File(picked.path),
                height: 300, width: double.infinity, fit: BoxFit.cover),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text("Rechoisir"),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
                  child: const Text("Confirmer"),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );

    if (confirmed == true) setState(() => newImagePath = picked.path);
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 16),
            const Text("Choisir une photo",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: Colors.deepOrange.withOpacity(0.1),
                    shape: BoxShape.circle),
                child: const Icon(Icons.camera_alt, color: Colors.deepOrange),
              ),
              title: const Text("Prendre une photo"),
              onTap: () => _pickImage(ImageSource.camera),
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    shape: BoxShape.circle),
                child: const Icon(Icons.photo_library, color: Colors.blue),
              ),
              title: const Text("Choisir depuis la galerie"),
              onTap: () => _pickImage(ImageSource.gallery),
            ),
            if (widget.currentUser.profileImagePath != null)
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      shape: BoxShape.circle),
                  child: const Icon(Icons.delete, color: Colors.red),
                ),
                title: const Text("Supprimer la photo",
                    style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => newImagePath = '');
                },
              ),
          ]),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Colors.deepOrange)),
        child: child!,
      ),
    );
    if (picked != null) setState(() => selectedDate = picked);
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    if (selectedSport == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Veuillez sélectionner un sport")));
      return;
    }
    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Veuillez entrer votre date de naissance")));
      return;
    }

    setState(() => _isSaving = true);

    final userProvider = Provider.of<UserProvider>(context, listen: false);

    String? finalImagePath = widget.currentUser.profileImagePath;
    if (newImagePath != null && newImagePath!.isNotEmpty) {
      final url = await _dbHelper.uploadProfileImage(
          newImagePath!, userProvider.currentUser!.id!);
      finalImagePath = url ?? newImagePath;
    } else if (newImagePath == '') {
      finalImagePath = null;
    }

    final birthDateStr =
        '${selectedDate!.year}-${selectedDate!.month}-${selectedDate!.day}';

    AppUser updatedUser = AppUser(
      id: widget.currentUser.id,
      firstName: firstNameController.text.trim(),
      lastName: lastNameController.text.trim(),
      phoneNumber: phoneController.text.trim(),
      password: widget.currentUser.password,
      sport: selectedSport!,
      birthDate: birthDateStr,
      profileImagePath: finalImagePath,
      city: selectedCity,
      region: selectedRegion,
      bio: bioController.text.trim().isNotEmpty
          ? bioController.text.trim()
          : null,
      showPhoneNumber: widget.currentUser.showPhoneNumber,
      showCity: widget.currentUser.showCity,
      showRegion: widget.currentUser.showRegion,
      showBirthDate: widget.currentUser.showBirthDate,
      showSport: widget.currentUser.showSport,
    );

    setState(() => _isSaving = false);
    if (!mounted) return;
    Navigator.pop(context, updatedUser);
  }

  ImageProvider? _getImageProvider(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return NetworkImage(path);
    final file = File(path);
    if (file.existsSync()) return FileImage(file);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final displayImagePath = newImagePath != null && newImagePath!.isNotEmpty
        ? newImagePath
        : (newImagePath == '' ? null : widget.currentUser.profileImagePath);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Modifier le profil"),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          _isSaving
              ? const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2)))
              : TextButton(
            onPressed: _saveProfile,
            child: const Text("Enregistrer",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(children: [

            // ── Photo de profil ──────────────────────────
            Container(
              width: double.infinity,
              color: Colors.deepOrange,
              padding: const EdgeInsets.only(bottom: 24, top: 8),
              child: Center(
                child: Stack(children: [
                  GestureDetector(
                    onTap: _showImageSourceSheet,
                    child: Container(
                      width: 100, height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        color: Colors.grey[300],
                      ),
                      child: ClipOval(
                        child: displayImagePath != null
                            ? Image(
                            image: _getImageProvider(displayImagePath)!,
                            fit: BoxFit.cover)
                            : const Icon(Icons.person,
                            size: 60, color: Colors.grey),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0, right: 0,
                    child: GestureDetector(
                      onTap: _showImageSourceSheet,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle,
                          border: Border.all(color: Colors.deepOrange, width: 1.5),
                        ),
                        child: const Icon(Icons.camera_alt,
                            color: Colors.deepOrange, size: 16),
                      ),
                    ),
                  ),
                ]),
              ),
            ),

            const SizedBox(height: 16),

            // ── Informations personnelles ────────────────
            _buildSection("Informations personnelles", [
              _buildField(
                controller: firstNameController,
                label: "Prénom",
                icon: Icons.person_outline,
                validator: (v) => v!.isEmpty ? "Champ obligatoire" : null,
                capitalization: TextCapitalization.words,
              ),
              _buildDivider(),
              _buildField(
                controller: lastNameController,
                label: "Nom",
                icon: Icons.person,
                validator: (v) => v!.isEmpty ? "Champ obligatoire" : null,
                capitalization: TextCapitalization.words,
              ),
              _buildDivider(),
              _buildField(
                controller: phoneController,
                label: "Téléphone",
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) => v!.length < 8 ? "Minimum 8 chiffres" : null,
              ),
              _buildDivider(),
              // Date de naissance
              InkWell(
                onTap: _pickDate,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(children: [
                    Icon(Icons.cake, color: Colors.grey[600], size: 22),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        selectedDate == null
                            ? "Date de naissance"
                            : "${selectedDate!.day.toString().padLeft(2, '0')}/"
                            "${selectedDate!.month.toString().padLeft(2, '0')}/"
                            "${selectedDate!.year}",
                        style: TextStyle(
                          fontSize: 16,
                          color: selectedDate == null
                              ? Colors.grey[500]
                              : Colors.black,
                        ),
                      ),
                    ),
                    Icon(Icons.calendar_today,
                        color: Colors.deepOrange, size: 18),
                  ]),
                ),
              ),
            ]),

            // ── Sport & Localisation ─────────────────────
            _buildSection("Sport & Localisation", [
              _buildDropdown<String>(
                value: selectedSport,
                label: "Sport pratiqué",
                icon: Icons.sports,
                items: sportsAfrique,
                onChanged: (v) => setState(() => selectedSport = v),
              ),
              _buildDivider(),
              _buildDropdown<String>(
                value: selectedRegion,
                label: "Région",
                icon: Icons.map,
                items: regionsBurkinaFaso,
                onChanged: (v) => setState(() {
                  selectedRegion = v;
                  selectedCity = null;
                }),
              ),
              _buildDivider(),
              _buildDropdown<String>(
                value: selectedCity,
                label: "Ville",
                icon: Icons.location_city,
                items: selectedRegion != null &&
                    villesByRegion.containsKey(selectedRegion)
                    ? villesByRegion[selectedRegion]!
                    : [],
                onChanged: (v) => setState(() => selectedCity = v),
              ),
            ]),

            // ── Bio ──────────────────────────────────────
            _buildSection("À propos", [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextFormField(
                  controller: bioController,
                  maxLines: 4,
                  maxLength: 200,
                  decoration: InputDecoration(
                    hintText: "Parlez de vous, votre niveau, vos objectifs...",
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ]),

            const SizedBox(height: 8),

            // ── Bouton Enregistrer ───────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveProfile,
                  icon: _isSaving
                      ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.check),
                  label: const Text("Enregistrer les modifications",
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepOrange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),
          ]),
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(title.toUpperCase(),
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey[500],
                letterSpacing: 0.8)),
      ),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(children: children),
      ),
      const SizedBox(height: 16),
    ]);
  }

  Widget _buildDivider() =>
      Divider(height: 1, indent: 52, color: Colors.grey[200]);

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textCapitalization: capitalization,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.grey[600]),
          border: InputBorder.none,
          focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.deepOrange, width: 1.5)),
          enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.transparent)),
        ),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required T? value,
    required String label,
    required IconData icon,
    required List<T> items,
    required void Function(T?) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: DropdownButtonFormField<T>(
        value: value,
        isExpanded: true,
        items: items
            .map((item) =>
            DropdownMenuItem<T>(value: item, child: Text(item.toString())))
            .toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.grey[600]),
          border: InputBorder.none,
          focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.deepOrange, width: 1.5)),
          enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.transparent)),
        ),
      ),
    );
  }
}