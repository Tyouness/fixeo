import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'artisan_edit_profile.dart'; // À créer
import 'artisan_reviews_page.dart'; // À créer
import 'artisan_settings_page.dart';
import '../../../splash_screen.dart';

class ArtisanProfileHub extends StatelessWidget {
  const ArtisanProfileHub({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final artisanColor = Colors.orange;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Mon Profil Pro", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white, elevation: 0, leading: const BackButton(color: Colors.black),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.orange));
          
          final data = snapshot.data!.data() as Map<String, dynamic>;
          final double avgRating = (data['avgRating'] ?? 0.0).toDouble();
          final int ratingCount = data['ratingCount'] ?? 0;
          final int jobsDone = data['jobsCompleted'] ?? 0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // 1. HEADER & BADGES
                Center(
                  child: CircleAvatar(
                    radius: 45, backgroundColor: artisanColor.withOpacity(0.1),
                    child: Text(data['displayName']?[0].toUpperCase() ?? "A", 
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: artisanColor)),
                  ),
                ),
                const SizedBox(height: 15),
                Text(data['displayName'] ?? "Entreprise", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                
                // BADGES DE VÉRIFICATION
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _Badge(label: "Pro Vérifié", isValid: user?.emailVerified ?? false, color: artisanColor),
                    const SizedBox(width: 8),
                    _Badge(label: "Mobile", isValid: data['phoneVerified'] ?? false, color: artisanColor),
                  ],
                ),
                
                const SizedBox(height: 25),

                // 2. GRILLE DE STATISTIQUES
                Row(
                  children: [
                    _StatCard(label: "Note", value: "${avgRating.toStringAsFixed(1)} ⭐", subValue: "($ratingCount avis)"),
                    const SizedBox(width: 15),
                    _StatCard(label: "Chantiers", value: "$jobsDone", subValue: "Terminés"),
                  ],
                ),

                const SizedBox(height: 30),

                // 3. MENU ACTIONS
                _MenuLink(
                  icon: Icons.storefront_outlined,
                  title: "Ma vitrine artisan",
                  subtitle: "Bio, spécialités, zone d'action",
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ArtisanEditProfilePage())),
                ),
                _MenuLink(
                  icon: Icons.star_outline_rounded,
                  title: "Avis clients",
                  subtitle: "Voir ce que les clients disent",
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ArtisanReviewsPage())),
                ),
                _MenuLink(
                  icon: Icons.settings_outlined,
                  title: "Compte & Sécurité",
                  subtitle: "Suppression, notifications",
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ArtisanSettingsPage())),
                ),
                
                const SizedBox(height: 30),
                
                TextButton.icon(
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if(context.mounted) Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) => const SplashScreen()), (route) => false
                    );
                  },
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text("Déconnexion", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                )
              ],
            ),
          );
        }
      ),
    );
  }
}

// COMPOSANTS UI INTERNES
class _StatCard extends StatelessWidget {
  final String label, value, subValue;
  const _StatCard({required this.label, required this.value, required this.subValue});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
        child: Column(
          children: [
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text(subValue, style: const TextStyle(color: Colors.grey, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label; final bool isValid; final Color color;
  const _Badge({required this.label, required this.isValid, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isValid ? color.withOpacity(0.1) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isValid ? color.withOpacity(0.3) : Colors.grey.shade300),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isValid ? color : Colors.grey)),
    );
  }
}

class _MenuLink extends StatelessWidget {
  final IconData icon; final String title, subtitle; final VoidCallback onTap;
  const _MenuLink({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0, margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.shade200)),
      child: ListTile(
        leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: Colors.orange)),
        title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}