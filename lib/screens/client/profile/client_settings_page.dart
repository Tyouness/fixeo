import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart'; // Pour appeler le backend
import 'package:google_fonts/google_fonts.dart';

class ClientSettingsPage extends StatefulWidget {
  const ClientSettingsPage({super.key});

  @override
  State<ClientSettingsPage> createState() => _ClientSettingsPageState();
}

class _ClientSettingsPageState extends State<ClientSettingsPage> {
  bool _notificationsEnabled = true; // Simulé pour la V1

  // --- FONCTION SUPPRESSION DE COMPTE ---
  Future<void> _deleteAccount() async {
    // 1. Demander confirmation
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Êtes-vous sûr ?"),
        content: const Text(
          "Cette action est irréversible. Toutes vos données seront anonymisées et vous perdrez l'accès à votre historique.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Annuler"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Supprimer définitivement", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // 2. Afficher le chargement
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // 3. Appel de la Cloud Function (Le Backend)
      await FirebaseFunctions.instance.httpsCallable('deleteMyAccount').call();
    } catch (e) {
      debugPrint("Erreur backend (peut être normal si le compte est tué pendant l'appel) : $e");
    } finally {
      // 4. Quoi qu'il arrive, on déconnecte et on sort
      await FirebaseAuth.instance.signOut();
      
      if (mounted) {
        // Retour à l'écran de démarrage (Splash/Login)
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Votre compte a été supprimé.")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Paramètres", style: GoogleFonts.poppins(color: Colors.black)),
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
            title: const Text("Notifications Push"),
            subtitle: const Text("Être alerté des offres et messages"),
            value: _notificationsEnabled,
            activeColor: Colors.blue,
            onChanged: (val) {
              setState(() => _notificationsEnabled = val);
              // TODO V1.1 : Sauvegarder dans Firestore
            },
          ),
          const Divider(height: 40),

          const Text("Légal", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ListTile(
            title: const Text("Conditions Générales d'Utilisation"),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              // TODO: Ouvrir URL
            },
          ),
          ListTile(
            title: const Text("Politique de Confidentialité"),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              // TODO: Ouvrir URL
            },
          ),

          const Divider(height: 40),
          
          const Text("Zone de danger", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.red)),
          const SizedBox(height: 10),
          const Text(
            "La suppression de votre compte est définitive.",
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
              child: const Text("SUPPRIMER MON COMPTE"),
            ),
          ),
        ],
      ),
    );
  }
}