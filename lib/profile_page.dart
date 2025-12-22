import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // ✅ AJOUTÉ POUR LA SUPPRESSION
import 'package:google_fonts/google_fonts.dart';
// ✅ IMPORTATION DE LA SOURCE DE LA PAGE D'ACCUEIL
import '../../main.dart'; 

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  // --- 🚪 DÉCONNEXION ---
  Future<void> _signOut(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const FixeoAppHome()),
        (route) => false,
      );
    }
  }

  // --- 🗑️ SUPPRESSION SÉCURISÉE DU COMPTE ---
  Future<void> _deleteAccount(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid;

    if (uid == null) return;

    try {
      // 1. Anonymisation des demandes dans Firestore pour protéger l'anonymat
      final demandesSnapshot = await FirebaseFirestore.instance
          .collection('demandes')
          .where('client_id', isEqualTo: uid)
          .get();

      for (var doc in demandesSnapshot.docs) {
        await doc.reference.update({
          'client_id': 'deleted_user', // On remplace l'ID par une valeur neutre
          'status': 'cancelled',       // On annule les chantiers en cours
        });
      }

      // 2. Suppression du document utilisateur dans la collection 'users'
      await FirebaseFirestore.instance.collection('users').doc(uid).delete();

      // 3. Suppression définitive du compte Firebase Auth
      await user?.delete();

      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const FixeoAppHome()),
          (route) => false,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Erreur lors de la suppression du compte. Une reconnexion peut être nécessaire."),
            backgroundColor: Colors.red,
          )
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? "Utilisateur";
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

            const SizedBox(height: 24),

            // 4. BOUTON SUPPRESSION DE COMPTE (🚨 NOUVEAU)
            _ProfileOption(
              icon: Icons.delete_forever_outlined,
              text: "Supprimer mon compte",
              textColor: Colors.red.shade700,
              iconColor: Colors.red.shade700,
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text("Supprimer le compte ?"),
                    content: const Text("Cette action est irréversible. Vos données seront anonymisées et vos demandes annulées."),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _deleteAccount(context);
                        }, 
                        child: const Text("Supprimer", style: TextStyle(color: Colors.red))
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 12),
            
            // 5. BOUTON DÉCONNEXION (Rouge)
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
  final Color? textColor;
  final Color? iconColor;

  const _ProfileOption({
    required this.icon, 
    required this.text, 
    required this.onTap,
    this.textColor,
    this.iconColor,
  });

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
          child: Icon(icon, color: iconColor ?? const Color(0xFF64748B), size: 22),
        ),
        title: Text(text, style: GoogleFonts.inter(fontWeight: FontWeight.w500, color: textColor ?? const Color(0xFF1E293B))),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Color(0xFFCBD5E1)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      ),
    );
  }
}