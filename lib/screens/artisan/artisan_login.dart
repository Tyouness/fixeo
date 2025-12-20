import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // IMPORTANT
import 'package:google_fonts/google_fonts.dart';
import 'artisan_home.dart';
import '../auth/verify_email_page.dart';

class ArtisanLoginPage extends StatefulWidget {
  const ArtisanLoginPage({super.key});

  @override
  State<ArtisanLoginPage> createState() => _ArtisanLoginPageState();
}

class _ArtisanLoginPageState extends State<ArtisanLoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  
  // --- NOUVEAUX CHAMPS V1 ---
  final nameController = TextEditingController(); 
  final phoneController = TextEditingController(); 
  
  bool isLoginMode = false; 
  bool isLoading = false;

 Future<void> validerFormulaire() async {
    setState(() => isLoading = true);
    try {
      UserCredential? credential;

      if (isLoginMode) {
        // 1. CONNEXION
        credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: emailController.text.trim(),
          password: passwordController.text.trim(),
        );
      } else {
        // 2. INSCRIPTION
        if (nameController.text.isEmpty || phoneController.text.isEmpty) {
          throw FirebaseAuthException(
            code: 'missing-fields', 
            message: "Nom de l'entreprise et téléphone requis."
          );
        }

        credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: emailController.text.trim(),
          password: passwordController.text.trim(),
        );

        // 3. CRÉATION DU PROFIL PRO DANS FIRESTORE
        await FirebaseFirestore.instance.collection('users').doc(credential.user!.uid).set({
          'uid': credential.user!.uid,
          'email': emailController.text.trim(),
          'displayName': nameController.text.trim(),
          'phone': phoneController.text.trim(),
          'phoneVerified': false, // Structure prête pour V1.1
          'role': 'artisan',
          'createdAt': FieldValue.serverTimestamp(),
          
          // --- CHAMPS STATS PRO (Initialisation) ---
          'avgRating': 0.0,
          'ratingCount': 0,
          'jobsCompleted': 0,
          'bio': '',
          'categories': [], // Multi-select prêt
          'city': '',
          'interventionRadius': 20, // Rayon par défaut en km
        });

        // 4. ENVOI DE L'EMAIL DE VÉRIFICATION
        await credential.user?.sendEmailVerification();
      }

      // --- LOGIQUE DE NAVIGATION ---
      if (mounted && credential != null) {
        final user = credential.user;
        
        // On rafraîchit l'état de l'utilisateur pour être sûr
        await user?.reload();

        if (user?.emailVerified == false) {
          // Redirection vers l'écran de blocage si pas vérifié
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const VerifyEmailPage(nextPage: ArtisanHomePage()),
            ),
          );
        } else {
          // Accès direct si déjà vérifié (cas du login classique)
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const ArtisanHomePage()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final artisanColor = Theme.of(context).colorScheme.secondary;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(elevation: 0, backgroundColor: Colors.white, leading: const BackButton(color: Colors.black)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Icon(Icons.handyman_rounded, size: 60, color: artisanColor),
              const SizedBox(height: 20),
              Text(isLoginMode ? "Espace Pro" : "Devenir Partenaire", style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 40),

              // CHAMPS INSCRIPTION
              if (!isLoginMode) ...[
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: "Nom de l'entreprise", prefixIcon: Icon(Icons.business)),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: "Téléphone", prefixIcon: Icon(Icons.phone)),
                ),
                const SizedBox(height: 16),
              ],

              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: "Email Pro", prefixIcon: Icon(Icons.email_outlined)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: "Mot de passe", prefixIcon: Icon(Icons.lock_outlined)),
              ),
              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isLoading ? null : validerFormulaire,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: artisanColor, 
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16)
                  ),
                  child: isLoading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(isLoginMode ? "SE CONNECTER" : "CRÉER MON COMPTE PRO"),
                ),
              ),
              
              TextButton(
                onPressed: () => setState(() => isLoginMode = !isLoginMode),
                child: Text(isLoginMode ? "S'inscrire" : "Se connecter"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}