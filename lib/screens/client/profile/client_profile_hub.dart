import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'client_settings_page.dart';
import 'client_edit_profile.dart'; // On va le créer juste après
import '../../../splash_screen.dart';

class ClientProfileHub extends StatelessWidget {
  const ClientProfileHub({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Mon Espace", style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      // 1. UTILISATION D'UN STREAMBUILDER POUR LE TEMPS RÉEL
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final data = snapshot.data!.data() as Map<String, dynamic>;
          final bool isEmailVerified = user?.emailVerified ?? false;
          final bool isPhoneVerified = data['phoneVerified'] ?? false;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // HEADER AVEC BADGES
                Center(
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 45,
                        backgroundColor: Colors.blue.shade50,
                        child: Text(
                          data['displayName'] != null && data['displayName'].isNotEmpty 
                              ? data['displayName'][0].toUpperCase() 
                              : (user?.email?[0].toUpperCase() ?? "C"),
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blue),
                        ),
                      ),
                      if (isEmailVerified)
                        const CircleAvatar(
                          radius: 14,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.verified, color: Colors.blue, size: 20),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                Text(data['displayName'] ?? "Utilisateur", style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
                
                // INDICATEURS DE VÉRIFICATION
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _VerificationBadge(label: "Email", isValid: isEmailVerified),
                    const SizedBox(width: 8),
                    _VerificationBadge(label: "Mobile", isValid: isPhoneVerified),
                  ],
                ),
                
                const SizedBox(height: 30),

                // MENU D'ACTIONS
                _MenuItem(
                  icon: Icons.edit_outlined,
                  title: "Modifier mes informations",
                  subtitle: "Nom, adresse, téléphone",
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClientEditProfilePage())),
                ),
                _MenuItem(
                  icon: Icons.settings_outlined,
                  title: "Paramètres & Compte",
                  subtitle: "Notifications, sécurité",
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClientSettingsPage())),
                ),
                _MenuItem(
                  icon: Icons.help_outline_rounded,
                  title: "Support client",
                  subtitle: "Besoin d'aide ?",
                  onTap: () { /* Prochaine étape */ },
                ),
                
                const SizedBox(height: 40),
                
                TextButton.icon(
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if(context.mounted) Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) => const SplashScreen()), (route) => false
                    );
                  },
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text("Se déconnecter", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                )
              ],
            ),
          );
        }
      ),
    );
  }
}

class _VerificationBadge extends StatelessWidget {
  final String label;
  final bool isValid;
  const _VerificationBadge({required this.label, required this.isValid});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isValid ? Colors.green.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isValid ? Colors.green.shade200 : Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Icon(isValid ? Icons.check_circle : Icons.error_outline, 
               size: 14, color: isValid ? Colors.green : Colors.grey),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, color: isValid ? Colors.green.shade700 : Colors.grey.shade600, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _MenuItem({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.shade200)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: Colors.blue),
        ),
        title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15)),
        subtitle: Text(subtitle, style: GoogleFonts.inter(fontSize: 12, color: Colors.grey)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}