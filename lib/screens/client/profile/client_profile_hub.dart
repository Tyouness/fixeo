import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'client_settings_page.dart';
import '../../../splash_screen.dart'; // Import nécessaire pour redémarrer l'appli

class ClientProfileHub extends StatelessWidget {
  const ClientProfileHub({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Mon Espace", style: GoogleFonts.poppins(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        // ✅ CORRECTION 1 : On ajoute explicitement la flèche de retour
        leading: const BackButton(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // HEADER (Rond avec la première lettre de l'email)
            CircleAvatar(
              radius: 40, 
              backgroundColor: Colors.blue.shade100, 
              child: Text(
                user?.email != null && user!.email!.isNotEmpty 
                    ? user.email![0].toUpperCase() 
                    : "C", 
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.blue),
              )
            ),
            const SizedBox(height: 10),
            Text(user?.email ?? "Email inconnu", style: GoogleFonts.inter(fontSize: 14, color: Colors.grey)),
            const SizedBox(height: 30),

            // MENU (Liste des options)
            _MenuItem(
              icon: Icons.settings, 
              title: "Paramètres & Compte", 
              onTap: () {
                 Navigator.push(context, MaterialPageRoute(builder: (_) => const ClientSettingsPage()));
              }
            ),
            
            const SizedBox(height: 40),
            
            // BOUTON DÉCONNEXION
            OutlinedButton.icon(
              onPressed: () async {
                // 1. On se déconnecte de Firebase
                await FirebaseAuth.instance.signOut();
                
                if(context.mounted) {
                  // ✅ CORRECTION 2 : On vide tout l'historique et on repart à zéro (Splash)
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => const SplashScreen()), 
                    (route) => false // Cette ligne interdit le retour en arrière
                  );
                }
              },
              icon: const Icon(Icons.logout, color: Colors.red),
              label: const Text("Se déconnecter", style: TextStyle(color: Colors.red)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15)
              ),
            )
          ],
        ),
      ),
    );
  }
}

// Composant pour les boutons du menu
class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const _MenuItem({required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      child: ListTile(
        leading: Icon(icon, color: Colors.blue),
        title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}