import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'artisan_settings_page.dart'; // <--- Import du fichier qu'on vient de créer

class ArtisanProfileHub extends StatelessWidget {
  const ArtisanProfileHub({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Mon Espace Pro", style: GoogleFonts.poppins(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Avatar Artisan (Orange)
            CircleAvatar(
              radius: 40, 
              backgroundColor: Colors.orange.shade100, 
              child: Text(
                user?.email != null && user!.email!.isNotEmpty 
                    ? user.email![0].toUpperCase() 
                    : "A", 
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.orange),
              )
            ),
            const SizedBox(height: 10),
            Text(user?.email ?? "Artisan", style: GoogleFonts.inter(fontSize: 14, color: Colors.grey)),
            const SizedBox(height: 30),

            // MENU : Paramètres
            Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
              child: ListTile(
                leading: const Icon(Icons.settings, color: Colors.orange),
                title: Text("Paramètres & Compte", style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                onTap: () {
                   Navigator.push(context, MaterialPageRoute(builder: (_) => const ArtisanSettingsPage()));
                },
              ),
            ),

            // Bouton Déconnexion
            OutlinedButton.icon(
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if(context.mounted) Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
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