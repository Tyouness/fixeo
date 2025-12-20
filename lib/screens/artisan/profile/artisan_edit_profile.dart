import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

class ArtisanEditProfilePage extends StatefulWidget {
  const ArtisanEditProfilePage({super.key});

  @override
  State<ArtisanEditProfilePage> createState() => _ArtisanEditProfilePageState();
}

class _ArtisanEditProfilePageState extends State<ArtisanEditProfilePage> {
  final bioController = TextEditingController();
  final cityController = TextEditingController();
  List<String> selectedCategories = [];
  bool isLoading = false;

  // Liste des catégories disponibles pour Fixeo
  final List<String> availableCategories = [
    "Plomberie", 
    "Électricité", 
    "Serrurerie", 
    "Peinture", 
    "Chauffage", 
    "Menuiserie"
  ];

  @override
  void initState() {
    super.initState();
    _loadArtisanData();
  }

  // 1. CHARGEMENT DES DONNÉES EXISTANTES
  Future<void> _loadArtisanData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    
    if (doc.exists) {
      final data = doc.data()!;
      setState(() {
        bioController.text = data['bio'] ?? '';
        cityController.text = data['city'] ?? '';
        // On récupère la liste des catégories déjà enregistrées
        selectedCategories = List<String>.from(data['categories'] ?? []);
      });
    }
  }

  // 2. ENREGISTREMENT DES MODIFICATIONS
  Future<void> _save() async {
    setState(() => isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'bio': bioController.text.trim(),
        'city': cityController.text.trim(),
        'categories': selectedCategories,
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Vitrine mise à jour avec succès !"), backgroundColor: Colors.green)
        );
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur lors de la mise à jour : $e"), backgroundColor: Colors.red)
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Ma Vitrine Pro", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600)),
        leading: const BackButton(color: Colors.black),
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Présentation de l'entreprise (Bio)", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(
              controller: bioController, 
              maxLines: 4, 
              decoration: InputDecoration(
                hintText: "Décrivez votre savoir-faire, vos années d'expérience...", 
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.grey.shade50,
              )
            ),
            const SizedBox(height: 25),

            const Text("Ville principale d'intervention", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(
              controller: cityController, 
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.location_city, color: Colors.orange), 
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.grey.shade50,
              )
            ),
            const SizedBox(height: 25),

            const Text("Mes Spécialités (Multi-sélection)", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            
            // SYSTÈME DE CHIPS POUR LE MULTI-SELECT
            Wrap(
              spacing: 8,
              runSpacing: 0,
              children: availableCategories.map((cat) {
                final isSelected = selectedCategories.contains(cat);
                return FilterChip(
                  label: Text(cat),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.orange.shade900 : Colors.black87,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  selected: isSelected,
                  selectedColor: Colors.orange.shade100,
                  checkmarkColor: Colors.orange.shade900,
                  onSelected: (bool value) {
                    setState(() {
                      if (value) {
                        selectedCategories.add(cat);
                      } else {
                        selectedCategories.remove(cat);
                      }
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 40),

            SizedBox(
              width: double.infinity, 
              height: 55,
              child: ElevatedButton(
                onPressed: isLoading ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange, 
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: isLoading 
                    ? const CircularProgressIndicator(color: Colors.white) 
                    : const Text("METTRE À JOUR MA VITRINE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}