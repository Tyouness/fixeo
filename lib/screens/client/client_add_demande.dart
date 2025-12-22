import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart'; 
import 'package:image_picker/image_picker.dart';      
import 'package:google_fonts/google_fonts.dart';
import '../../constants/categories.dart';

class ClientAddDemandePage extends StatefulWidget {
  final String? preselectedCategory; 
  final Map<String, dynamic>? demandeExistante; 
  final String? idDemande;

  const ClientAddDemandePage({
    super.key, 
    this.preselectedCategory, 
    this.demandeExistante, 
    this.idDemande
  }); 

  @override
  State<ClientAddDemandePage> createState() => _ClientAddDemandePageState();
}

class _ClientAddDemandePageState extends State<ClientAddDemandePage> {
  final titreController = TextEditingController();
  final descriptionController = TextEditingController();
  final adresseController = TextEditingController();
  final phoneController = TextEditingController();
  
  late String categorieSelectionnee;
  final List<String> categories = FixeoCategories.kCategories;
  
  final List<XFile> _selectedImages = [];
  List<dynamic> _existingUrls = []; 
  
  final ImagePicker _picker = ImagePicker();
  String urgenceSelectionnee = "Normal"; 
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    
    if (widget.demandeExistante != null) {
      titreController.text = widget.demandeExistante!['title'] ?? "";
      descriptionController.text = widget.demandeExistante!['description'] ?? "";
      adresseController.text = widget.demandeExistante!['address'] ?? "";
      phoneController.text = widget.demandeExistante!['phone'] ?? "";
      categorieSelectionnee = widget.demandeExistante!['category'] ?? categories.first;
      urgenceSelectionnee = widget.demandeExistante!['urgency'] ?? "Normal";
      _existingUrls = widget.demandeExistante!['images'] ?? [];
    } else {
      categorieSelectionnee = widget.preselectedCategory ?? categories.first;
    }
  }

  // --- 📸 SÉLECTION D'IMAGES ---
  Future<void> _pickImage(ImageSource source) async {
    if ((_selectedImages.length + _existingUrls.length) >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Maximum 5 photos autorisées.")));
      return;
    }
    try {
      final XFile? pickedFile = await _picker.pickImage(source: source, imageQuality: 70);
      if (pickedFile != null) {
        setState(() { _selectedImages.add(pickedFile); });
      }
    } catch (e) {
      debugPrint("Erreur sélection image: $e");
    }
  }

  // --- ☁️ ENVOI VERS FIREBASE STORAGE ---
  Future<List<String>> _uploadImages(String userId) async {
    List<String> imageUrls = [];
    for (var i = 0; i < _selectedImages.length; i++) {
      String fileName = 'demandes/$userId/${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
      Reference ref = FirebaseStorage.instance.ref().child(fileName);
      Uint8List fileBytes = await _selectedImages[i].readAsBytes();
      await ref.putData(fileBytes, SettableMetadata(contentType: 'image/jpeg'));
      String url = await ref.getDownloadURL();
      imageUrls.add(url);
    }
    return imageUrls;
  }

  Future<void> envoyerDemande() async {
    if (titreController.text.trim().isEmpty || 
        descriptionController.text.trim().isEmpty || 
        adresseController.text.trim().isEmpty || 
        phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tous les champs sont obligatoires.'), backgroundColor: Colors.red)
      );
      return;
    }

    setState(() { isSubmitting = true; });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // 1. Upload des nouvelles images
      List<String> nouvellesUrls = await _uploadImages(user.uid);
      List<String> toutesLesUrls = [..._existingUrls.cast<String>(), ...nouvellesUrls];

      // ✅ RÉCUPÉRATION DE L'EMAIL POUR LES NOTIFICATIONS
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final String emailClient = userDoc.data()?['email'] ?? user.email ?? "";

      final Map<String, dynamic> demandeData = {
        'title': titreController.text.trim(),
        'description': descriptionController.text.trim(),
        'category': categorieSelectionnee,
        'address': adresseController.text.trim(),
        'phone': phoneController.text.trim(),
        'urgency': urgenceSelectionnee, 
        'images': toutesLesUrls,
        'updatedAt': FieldValue.serverTimestamp(),
        'client_email': emailClient, // ✅ AJOUTÉ : Indispensable pour les mails automatiques
      };

      if (widget.idDemande != null) {
        // Mode MODIFICATION
        await FirebaseFirestore.instance.collection('demandes').doc(widget.idDemande).update(demandeData);
      } else {
        // Mode CRÉATION
        final String pseudo = userDoc.data()?['displayName'] ?? "Utilisateur";
        
        demandeData['client_id'] = user.uid;
        demandeData['client_pseudo'] = pseudo;
        demandeData['status'] = 'pending';
        demandeData['createdAt'] = FieldValue.serverTimestamp();
        demandeData['artisan_id'] = null;
        demandeData['isRated'] = false;

        await FirebaseFirestore.instance.collection('demandes').add(demandeData);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.idDemande != null ? 'Demande mise à jour !' : 'Demande publiée !'), 
            backgroundColor: Colors.green
          )
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() { isSubmitting = false; });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Une erreur est survenue lors de l'enregistrement."), backgroundColor: Colors.red)
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String labelBouton = widget.idDemande != null ? "METTRE À JOUR" : "PUBLIER MA DEMANDE";

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white, 
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Color(0xFF1E293B)), 
          onPressed: () => Navigator.pop(context)
        ),
        title: Text(widget.idDemande != null ? "Modifier la demande" : "Nouvelle demande", 
          style: GoogleFonts.poppins(color: const Color(0xFF1E293B), fontWeight: FontWeight.w600, fontSize: 16)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.idDemande != null ? "Mettre à jour" : "Dites-nous tout.", 
                style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 32),

              const _Label("Photos (5 maximum)"),
              SizedBox(
                height: 100,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    GestureDetector(
                      onTap: () => _pickImage(ImageSource.gallery),
                      child: Container(
                        width: 100, 
                        decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.add_a_photo_outlined, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ..._existingUrls.asMap().entries.map((entry) {
                      return _PhotoThumbnail(
                        image: NetworkImage(entry.value),
                        onDelete: () => setState(() => _existingUrls.removeAt(entry.key)),
                      );
                    }),
                    ..._selectedImages.asMap().entries.map((entry) {
                      return _PhotoThumbnail(
                        image: FileImage(File(entry.value.path)),
                        onDelete: () => setState(() => _selectedImages.removeAt(entry.key)),
                      );
                    }),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              const _Label("Catégorie"),
              _buildDropdown(categories, categorieSelectionnee, (val) => setState(() => categorieSelectionnee = val!)),
              
              const SizedBox(height: 20),
              const _Label("Urgence"),
              _buildDropdown(["Normal", "Urgent", "Immédiat"], urgenceSelectionnee, (val) => setState(() => urgenceSelectionnee = val!)),

              const SizedBox(height: 20),
              const _Label("Titre"),
              TextField(controller: titreController, decoration: const InputDecoration(hintText: "Ex: Fuite d'eau cuisine")),
              
              const SizedBox(height: 20),
              const _Label("Adresse d'intervention"),
              TextField(controller: adresseController, decoration: const InputDecoration(hintText: "Adresse complète")),

              const SizedBox(height: 20),
              const _Label("Numéro de téléphone"),
              TextField(controller: phoneController, keyboardType: TextInputType.phone, decoration: const InputDecoration(hintText: "06 00 00 00 00")),
              
              const SizedBox(height: 20),
              const _Label("Détails de la panne"),
              TextField(controller: descriptionController, maxLines: 3, decoration: const InputDecoration(hintText: "Expliquez le problème...")),
              
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : envoyerDemande,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor, 
                    foregroundColor: Colors.white, 
                    padding: const EdgeInsets.symmetric(vertical: 18), 
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))
                  ),
                  child: isSubmitting 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                    : Text(labelBouton, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(List<String> items, String current, Function(String?) onChange) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: current, isExpanded: true, items: items.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: onChange,
        ),
      ),
    );
  }
}

class _PhotoThumbnail extends StatelessWidget {
  final ImageProvider image;
  final VoidCallback onDelete;
  const _PhotoThumbnail({required this.image, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          margin: const EdgeInsets.only(right: 10),
          width: 100, 
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12), 
            image: DecorationImage(image: image, fit: BoxFit.cover)
          ),
        ),
        Positioned(
          right: 15, top: 5, 
          child: GestureDetector(
            onTap: onDelete, 
            child: const CircleAvatar(radius: 10, backgroundColor: Colors.red, child: Icon(Icons.close, size: 12, color: Colors.white))
          )
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.only(bottom: 8.0), child: Text(text, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: const Color(0xFF1E293B))));
  }
}