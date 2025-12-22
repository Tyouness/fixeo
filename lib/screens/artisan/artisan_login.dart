import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'artisan_home.dart';
import '../auth/verify_email_page.dart';
import 'package:flutter/foundation.dart' show kIsWeb; 
import 'package:firebase_messaging/firebase_messaging.dart'; // ✅ AJOUTÉ POUR LE TOKEN

// --- IMPORT DE LA SOURCE DE VÉRITÉ ---
import '../../constants/categories.dart'; 
// ✅ IMPORT DE LA SOURCE DE LA PAGE D'ACCUEIL
import '../../main.dart'; 

class ArtisanLoginPage extends StatefulWidget {
  const ArtisanLoginPage({super.key});

  @override
  State<ArtisanLoginPage> createState() => _ArtisanLoginPageState();
}

class _ArtisanLoginPageState extends State<ArtisanLoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  
  // --- CHAMPS V1 PRO ---
  final nameController = TextEditingController(); 
  final phoneController = TextEditingController(); 
  final siretController = TextEditingController(); 
  final addressController = TextEditingController(); 
  
  // --- GESTION DES CATÉGORIES ---
  List<String> selectedCategories = []; 

  bool isLoginMode = true; 
  bool isLoading = false;

  // --- 🛡️ GESTIONNAIRE D'ERREURS PERSONNALISÉ ---
  String _getFriendlyErrorMessage(dynamic e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'user-not-found':
          return "Aucun compte pro ne correspond à cet email.";
        case 'wrong-password':
          return "Mot de passe incorrect.";
        case 'email-already-in-use':
          return "Cet email est déjà utilisé par un autre compte.";
        case 'invalid-email':
          return "L'adresse email n'est pas valide.";
        case 'network-request-failed':
          return "Erreur réseau. Vérifiez votre connexion.";
        default:
          return "Une erreur est survenue lors de la connexion.";
      }
    }
    return "Une erreur inattendue est survenue. Veuillez réessayer.";
  }

  // --- 🕵️ GÉNÉRATEUR DE PSEUDONYME ---
  String _generatePseudo() {
    final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final String suffix = timestamp.substring(timestamp.length - 4);
    return "Artisan_$suffix";
  }

  // --- 🔔 LOGIQUE DE MISE À JOUR DU TOKEN FCM ---
  Future<void> _updateFCMToken(String uid) async {
    try {
      String? token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'fcmToken': token,
          'lastTokenUpdate': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint("Erreur Token FCM Artisan: $e");
    }
  }

  // --- ✅ SÉCURITÉ ET VÉRIFICATION DE PROFIL COMPLET ---
  Future<void> _navigateUser(User user) async {
    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    
    if (doc.exists) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      String role = data['role'] ?? 'client';
      
      bool isProfileIncomplete = data['artisan_profile'] == null || 
                                 data['artisan_profile']['siret'] == null;

      if (mounted) {
        if (role == 'client') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Accès refusé : Ce compte est un compte Client."), backgroundColor: Colors.orange)
          );
          await FirebaseAuth.instance.signOut();
        } 
        else if (isProfileIncomplete) {
          setState(() {
            isLoginMode = false; 
            emailController.text = user.email ?? '';
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Veuillez finaliser votre profil professionnel (SIRET, spécialités...)."), backgroundColor: Colors.blue)
          );
        } else {
          // ✅ MISE À JOUR DU TOKEN AVANT D'ENTRER SUR L'ACCUEIL
          await _updateFCMToken(user.uid);
          
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const ArtisanHomePage()),
            (route) => false,
          );
        }
      }
    } else {
      if (mounted) {
        setState(() {
          isLoginMode = false; 
          emailController.text = user.email ?? '';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Bienvenue ! Veuillez créer votre profil artisan pour continuer."), backgroundColor: Colors.blue)
        );
      }
    }
  }

  // --- ✅ CONNEXION GMAIL ---
  Future<void> _signInWithGmail() async {
    setState(() => isLoading = true);
    try {
      GoogleAuthProvider googleProvider = GoogleAuthProvider();
      UserCredential credential;

      if (kIsWeb) {
        credential = await FirebaseAuth.instance.signInWithPopup(googleProvider);
      } else {
        credential = await FirebaseAuth.instance.signInWithProvider(googleProvider);
      }
      
      if (credential.user != null) {
        await _navigateUser(credential.user!); 
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_getFriendlyErrorMessage(e)), backgroundColor: Colors.red)
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> validerFormulaire() async {
    setState(() => isLoading = true);
    try {
      UserCredential? credential;

      if (isLoginMode) {
        credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: emailController.text.trim(),
          password: passwordController.text.trim(),
        );
      } else {
        if (nameController.text.isEmpty || phoneController.text.isEmpty || 
            siretController.text.isEmpty || addressController.text.isEmpty ||
            selectedCategories.isEmpty) {
          throw Exception("Tous les champs sont obligatoires.");
        }

        User? currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser == null) {
          credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );
          currentUser = credential.user;
        }

        final String anonymousPseudo = _generatePseudo();
        
        // ✅ RÉCUPÉRATION DU TOKEN POUR LE NOUVEL ARTISAN
        String? fcmToken = await FirebaseMessaging.instance.getToken();

        await FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).set({
          'uid': currentUser.uid,
          'email': emailController.text.trim(),
          'displayName': anonymousPseudo, 
          'realName': nameController.text.trim(), 
          'role': 'artisan',
          'fcmToken': fcmToken, // ✅ ENREGISTRÉ ICI
          'createdAt': FieldValue.serverTimestamp(),
          'artisan_profile': {
            'phone': phoneController.text.trim(),
            'siret': siretController.text.trim(),
            'address': addressController.text.trim(),
            'categories': selectedCategories,
            'avgRating': 0.0,
            'ratingCount': 0,
            'jobsCompleted': 0,
            'bio': '',
            'interventionRadius': 20,
          }
        }, SetOptions(merge: true));

        if (credential != null) await currentUser.sendEmailVerification();
      }

      if (mounted && FirebaseAuth.instance.currentUser != null) {
        await _navigateUser(FirebaseAuth.instance.currentUser!);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_getFriendlyErrorMessage(e)), backgroundColor: Colors.red),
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
      appBar: AppBar(
        elevation: 0, 
        backgroundColor: Colors.white, 
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushAndRemoveUntil(
                context, 
                MaterialPageRoute(builder: (context) => const FixeoAppHome()), 
                (route) => false
              );
            }
          }
        )
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Icon(Icons.handyman_rounded, size: 60, color: artisanColor),
              const SizedBox(height: 20),
              Text(isLoginMode ? "Espace Pro" : "Finaliser le profil", style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 40),

              if (!isLoginMode) ...[
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: "Nom de l'entreprise", prefixIcon: Icon(Icons.business)),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: siretController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Numéro SIRET", prefixIcon: Icon(Icons.fact_check_outlined)),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: "Téléphone", prefixIcon: Icon(Icons.phone)),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: "Adresse du siège", prefixIcon: Icon(Icons.location_on_outlined)),
                ),
                const SizedBox(height: 24),
                
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text("Vos spécialités", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14)),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: FixeoCategories.kCategories.map((category) {
                    final bool isSelected = selectedCategories.contains(category);
                    return FilterChip(
                      label: Text(category),
                      selected: isSelected,
                      onSelected: (bool selected) {
                        setState(() {
                          selected ? selectedCategories.add(category) : selectedCategories.remove(category);
                        });
                      },
                      selectedColor: artisanColor.withOpacity(0.2),
                      checkmarkColor: artisanColor,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
              ],

              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: "Email Pro", prefixIcon: Icon(Icons.email_outlined)),
              ),
              const SizedBox(height: 16),
              if (isLoginMode) TextField(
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
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: isLoading 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(isLoginMode ? "SE CONNECTER" : "VALIDER MON PROFIL PRO"),
                ),
              ),

              if (isLoginMode) ...[
                const SizedBox(height: 24),
                Row(children: [const Expanded(child: Divider()), Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text("OU", style: GoogleFonts.inter(color: Colors.grey, fontSize: 12))), const Expanded(child: Divider())]),
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: isLoading ? null : _signInWithGmail,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.network('https://upload.wikimedia.org/wikipedia/commons/thumb/7/7e/Gmail_icon_%282020%29.svg/512px-Gmail_icon_%282020%29.svg.png', height: 18),
                      const SizedBox(width: 12),
                      Text("Continuer avec Gmail", style: GoogleFonts.inter(color: const Color(0xFF1E293B), fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
              
              TextButton(
                onPressed: () => setState(() => isLoginMode = !isLoginMode),
                child: Text(isLoginMode ? "Nouveau partenaire ? S'inscrire" : "Déjà partenaire ? Se connecter"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}