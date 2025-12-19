import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

class ClientAddDemandePage extends StatefulWidget {
  const ClientAddDemandePage({super.key});

  @override
  State<ClientAddDemandePage> createState() => _ClientAddDemandePageState();
}

class _ClientAddDemandePageState extends State<ClientAddDemandePage> {
  final titreController = TextEditingController();
  final descriptionController = TextEditingController();
  final adresseController = TextEditingController();
  final phoneController = TextEditingController();
  
  String categorieSelectionnee = 'Plomberie';
  final List<String> categories = ['Plomberie', 'Électricité', 'Serrurerie', 'Peinture', 'Jardinage', 'Autre'];
  bool isSubmitting = false;

  Future<void> envoyerDemande() async {
    // 1. Validation
    if (titreController.text.isEmpty || 
        descriptionController.text.isEmpty || 
        adresseController.text.isEmpty || 
        phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tous les champs sont obligatoires.'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() { isSubmitting = true; });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Utilisateur non connecté");

      // 2. Envoi vers Firestore (Clés en Anglais)
      await FirebaseFirestore.instance.collection('demandes').add({
        // CRITIQUE : Identifiants pour le filtrage
        'client_id': user.uid,
        'client_email': user.email,
        
        // Données métiers
        'title': titreController.text,
        'description': descriptionController.text,
        'category': categorieSelectionnee,
        'address': adresseController.text,
        'phone': phoneController.text,
        
        // Suivi (Anglais pour la DB)
        'status': 'pending', // IMPORTANT
        'createdAt': FieldValue.serverTimestamp(), // IMPORTANT pour le tri
        
        // Champs futurs
        'artisan_id': null,
        'isRated': false,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Demande publiée !'),
            backgroundColor: Theme.of(context).primaryColor,
          ),
        );
        Navigator.pop(context);
      }

    } catch (e) {
      setState(() { isSubmitting = false; });
      debugPrint("Erreur envoi: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // (Le reste de votre design est parfait, je ne le change pas)
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Nouvelle demande", style: GoogleFonts.poppins(color: const Color(0xFF1E293B), fontWeight: FontWeight.w600, fontSize: 16)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Dites-nous tout.", style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
              const SizedBox(height: 8),
              Text("Remplissez ce formulaire pour qu'un artisan puisse intervenir.", style: GoogleFonts.inter(fontSize: 15, color: const Color(0xFF64748B))),
              const SizedBox(height: 32),

              _Label("Catégorie"),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: categorieSelectionnee,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF64748B)),
                    items: categories.map((String value) {
                      return DropdownMenuItem<String>(value: value, child: Text(value, style: GoogleFonts.inter(fontSize: 16, color: const Color(0xFF1E293B))));
                    }).toList(),
                    onChanged: (newValue) => setState(() => categorieSelectionnee = newValue!),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              _Label("Titre"),
              TextField(controller: titreController, decoration: const InputDecoration(hintText: "Ex: Fuite d'eau cuisine", prefixIcon: Icon(Icons.title))),
              const SizedBox(height: 20),

              _Label("Adresse d'intervention"),
              TextField(controller: adresseController, decoration: const InputDecoration(hintText: "10 rue de la Paix, Paris", prefixIcon: Icon(Icons.location_on_outlined))),
              const SizedBox(height: 20),

              _Label("Numéro de téléphone"),
              TextField(controller: phoneController, keyboardType: TextInputType.phone, decoration: const InputDecoration(hintText: "06 12 34 56 78", prefixIcon: Icon(Icons.phone_outlined))),
              const SizedBox(height: 20),

              _Label("Détails"),
              TextField(controller: descriptionController, maxLines: 3, decoration: const InputDecoration(hintText: "Code porte, étage, détails...", alignLabelWithHint: true)),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : envoyerDemande,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: isSubmitting 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text("PUBLIER MA DEMANDE", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(text, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: const Color(0xFF1E293B))),
    );
  }
}