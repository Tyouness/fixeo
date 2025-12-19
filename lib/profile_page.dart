import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'main.dart'; // Pour rediriger vers l'accueil après déconnexion

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _signOut(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) {
      // On vide toute la pile de navigation et on revient à l'écran ChoixRole
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const FixeoApp()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? "Utilisateur";
    // On extrait la première lettre pour l'avatar
    final String initial = email.isNotEmpty ? email[0].toUpperCase() : "?";

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Mon Profil",
          style: GoogleFonts.poppins(color: const Color(0xFF1E293B), fontWeight: FontWeight.w600, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 20),
            
            // 1. GROS AVATAR
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 5))
                ],
              ),
              child: Center(
                child: Text(
                  initial,
                  style: GoogleFonts.poppins(fontSize: 40, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor),
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // 2. EMAIL
            Text(
              email,
              style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B)),
            ),
            Text(
              "Compte vérifié",
              style: GoogleFonts.inter(fontSize: 14, color: Colors.green),
            ),

            const SizedBox(height: 40),

            // 3. MENU D'ACTIONS
            _ProfileOption(
              icon: Icons.settings_outlined, 
              text: "Paramètres du compte", 
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Bientôt disponible !")));
              }
            ),
            _ProfileOption(
              icon: Icons.help_outline_rounded, 
              text: "Aide & Support", 
              onTap: () {
                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Contactez support@fixeo.com")));
              }
            ),
            _ProfileOption(
              icon: Icons.description_outlined, 
              text: "Conditions d'utilisation", 
              onTap: () {}
            ),

            const SizedBox(height: 20),
            
            // 4. BOUTON DÉCONNEXION (Rouge)
            InkWell(
              onTap: () => _signOut(context),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red.shade100),
                ),
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, color: Colors.red.shade700),
                    const SizedBox(width: 16),
                    Text(
                      "Se déconnecter",
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.red.shade700),
                    ),
                    const Spacer(),
                    Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.red.shade300),
                  ],
                ),
              ),
            ),
             const SizedBox(height: 20),
             Text(
              "Fixeo App v1.0.0",
              style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade400),
            ),
          ],
        ),
      ),
    );
  }
}

// Widget pour les boutons du menu
class _ProfileOption extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  const _ProfileOption({required this.icon, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: const Color(0xFFF1F5F9), shape: BoxShape.circle),
          child: Icon(icon, color: const Color(0xFF64748B), size: 22),
        ),
        title: Text(text, style: GoogleFonts.inter(fontWeight: FontWeight.w500, color: const Color(0xFF1E293B))),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Color(0xFFCBD5E1)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      ),
    );
  }
}