import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'main.dart'; // Pour aller vers l'écran de choix si pas connecté
import 'screens/client/client_home.dart';
import 'screens/artisan/artisan_home.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuthAndRedirect();
  }

  // LOGIQUE DE REDIRECTION INTELLIGENTE
  Future<void> _checkAuthAndRedirect() async {
    await Future.delayed(const Duration(seconds: 2)); // Délai esthétique

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      // Cas 1 : Pas connecté -> On va au choix du rôle
      _goTo(const FixeoAppHome());
    } else {
      // Cas 2 : Connecté -> On regarde qui c'est dans la DB
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists) {
          final role = doc.data()?['role'];
          if (role == 'artisan') {
            _goTo(const ArtisanHomePage());
          } else {
            _goTo(const ClientHomePage());
          }
        } else {
          // Sécurité : Si pas de profil, on suppose Client par défaut
          _goTo(const ClientHomePage());
        }
      } catch (e) {
        // En cas d'erreur, on déconnecte
        await FirebaseAuth.instance.signOut();
        _goTo(const FixeoAppHome());
      }
    }
  }

  void _goTo(Widget page) {
    if (mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => page));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo Simple
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.build_rounded, size: 60, color: Colors.blue),
            ),
            const SizedBox(height: 20),
            Text("Fixeo", style: GoogleFonts.poppins(fontSize: 30, fontWeight: FontWeight.bold)),
            const SizedBox(height: 50),
            const CircularProgressIndicator(strokeWidth: 2),
          ],
        ),
      ),
    );
  }
}