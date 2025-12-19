import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:google_fonts/google_fonts.dart';

class ArtisanSettingsPage extends StatefulWidget {
  const ArtisanSettingsPage({super.key});

  @override
  State<ArtisanSettingsPage> createState() => _ArtisanSettingsPageState();
}

class _ArtisanSettingsPageState extends State<ArtisanSettingsPage> {
  bool _notificationsEnabled = true;

  // --- FONCTION SUPPRESSION DE COMPTE (Backend) ---
  Future<void> _deleteAccount() async {
    // 1. Confirmation
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Supprimer mon compte Pro ?"),
        content: const Text(
          "Attention : Cette action est définitive. Vous perdrez votre historique de chantiers et votre accès.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Annuler"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Supprimer", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // 2. Chargement
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Colors.orange)),
    );

    try {
      // 3. Appel Cloud Function
      await FirebaseFunctions.instance.httpsCallable('deleteMyAccount').call();
    } catch (e) {
      debugPrint("Erreur backend (possible si token invalidé pendant l'appel) : $e");
    } finally {
      // 4. Déconnexion forcée
      await FirebaseAuth.instance.signOut();
      
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Compte artisan supprimé.")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Paramètres Pro", style: GoogleFonts.poppins(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text("Préférences", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 10),
          SwitchListTile(
            title: const Text("Notifications de chantier"),
            subtitle: const Text("Recevoir les nouvelles demandes"),
            value: _notificationsEnabled,
            activeColor: Colors.orange,
            onChanged: (val) {
              setState(() => _notificationsEnabled = val);
            },
          ),
          const Divider(height: 40),

          const Text("Légal", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ListTile(
            title: const Text("CGU Artisans"),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {},
          ),
          
          const Divider(height: 40),
          
          const Text("Zone de danger", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.red)),
          const SizedBox(height: 10),
          const Text(
            "Vous quitterez la plateforme Fixeo définitivement.",
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),
          
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade50,
                elevation: 0,
                foregroundColor: Colors.red,
              ),
              onPressed: _deleteAccount,
              child: const Text("SUPPRIMER MON COMPTE ARTISAN"),
            ),
          ),
        ],
      ),
    );
  }
}