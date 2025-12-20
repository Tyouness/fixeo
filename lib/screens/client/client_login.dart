import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart'; 
import 'client_home.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/verify_email_page.dart';

class ClientLoginPage extends StatefulWidget {
  const ClientLoginPage({super.key});

  @override
  State<ClientLoginPage> createState() => _ClientLoginPageState();
}

class _ClientLoginPageState extends State<ClientLoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  
  // Bascule entre Connexion et Inscription
  bool isLoginMode = false; 

  Future<void> validerFormulaire() async {
    if (isLoginMode) {
      await connexion();
    } else {
      await inscription();
    }
  }

  Future<void> inscription() async {
    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      // 1. CRÉATION DU PROFIL FIRESTORE (Nouveau pour le client)
      await FirebaseFirestore.instance.collection('users').doc(credential.user!.uid).set({
        'uid': credential.user!.uid,
        'email': emailController.text.trim(),
        'displayName': '', 
        'phone': '',
        'address': '',
        'role': 'client',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 2. ENVOI DE L'EMAIL DE VÉRIFICATION
      await credential.user?.sendEmailVerification();

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const VerifyEmailPage(nextPage: ClientHomePage())),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  Future<void> connexion() async {
    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
      
      if (mounted) {
        // Si l'email n'est pas vérifié, on bloque
        if (credential.user?.emailVerified == false) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const VerifyEmailPage(nextPage: ClientHomePage())),
          );
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const ClientHomePage()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView( 
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              
              // LOGO
              Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.person_rounded, size: 40, color: Theme.of(context).primaryColor),
                ),
              ),
              const SizedBox(height: 24),

              // TITRES
              Text(
                isLoginMode ? "Bon retour !" : "Créer un compte",
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 28, 
                  fontWeight: FontWeight.bold, 
                  color: const Color(0xFF1E293B)
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isLoginMode 
                  ? "Connectez-vous pour gérer vos demandes." 
                  : "Rejoignez Fixeo pour trouver un artisan.",
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 15, color: const Color(0xFF64748B)),
              ),
              
              const SizedBox(height: 40),

              // CHAMPS
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: "Email",
                  prefixIcon: Icon(Icons.email_outlined),
                  hintText: "exemple@email.com",
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "Mot de passe",
                  prefixIcon: Icon(Icons.lock_outlined),
                  hintText: "••••••",
                ),
              ),
              
              const SizedBox(height: 32),

              // BOUTON ACTION
              ElevatedButton(
                onPressed: validerFormulaire,
                child: Text(
                  isLoginMode ? "SE CONNECTER" : "S'INSCRIRE",
                  style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              
              const SizedBox(height: 24),

              // BASCULE
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isLoginMode ? "Pas encore de compte ?" : "Déjà un compte ?",
                    style: GoogleFonts.inter(color: const Color(0xFF64748B)),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        isLoginMode = !isLoginMode;
                      });
                    },
                    child: Text(
                      isLoginMode ? "S'inscrire" : "Se connecter",
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}