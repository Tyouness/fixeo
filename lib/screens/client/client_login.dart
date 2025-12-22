import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart'; 
import 'client_home.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/verify_email_page.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../artisan/artisan_home.dart';
import 'package:firebase_messaging/firebase_messaging.dart'; // ✅ AJOUTÉ POUR LE TOKEN

// ✅ IMPORTATION DE LA SOURCE DE LA PAGE D'ACCUEIL (FixeoAppHome)
import '../../main.dart'; 

class ClientLoginPage extends StatefulWidget {
  const ClientLoginPage({super.key});

  @override
  State<ClientLoginPage> createState() => _ClientLoginPageState();
}

class _ClientLoginPageState extends State<ClientLoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  
  bool isLoginMode = true; 
  bool isLoading = false;

  // --- 🛡️ GESTIONNAIRE D'ERREURS PERSONNALISÉ ---
  String _getFriendlyErrorMessage(dynamic e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'user-not-found':
          return "Aucun compte ne correspond à cet email.";
        case 'wrong-password':
          return "Mot de passe incorrect.";
        case 'email-already-in-use':
          return "Cette adresse email est déjà utilisée par un autre compte.";
        case 'invalid-email':
          return "L'adresse email n'est pas valide.";
        case 'user-disabled':
          return "Ce compte a été désactivé.";
        case 'weak-password':
          return "Le mot de passe est trop faible.";
        case 'operation-not-allowed':
          return "L'opération n'est pas autorisée.";
        case 'network-request-failed':
          return "Erreur réseau. Vérifiez votre connexion internet.";
        default:
          return "Une erreur est survenue lors de l'authentification.";
      }
    }
    return "Une erreur inattendue est survenue. Veuillez réessayer.";
  }

  // --- 🕵️ GÉNÉRATEUR DE PSEUDONYME ---
  String _generatePseudo() {
    final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final String suffix = timestamp.substring(timestamp.length - 4);
    return "Utilisateur_$suffix";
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
      debugPrint("Erreur Token FCM: $e");
    }
  }

  // --- LOGIQUE DE SYNCHRONISATION FIRESTORE ---
  Future<void> _syncSocialProfile(User user) async {
    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    
    // ✅ RÉCUPÉRATION DU TOKEN POUR LES RÉSEAUX SOCIAUX
    String? fcmToken = await FirebaseMessaging.instance.getToken();

    if (!doc.exists) {
      final String anonymousPseudo = _generatePseudo();
      
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email,
        'displayName': anonymousPseudo,
        'realName': user.displayName ?? '', 
        'phone': user.phoneNumber ?? '',
        'role': 'client', 
        'createdAt': FieldValue.serverTimestamp(),
        'address': '',
        'fcmToken': fcmToken, // ✅ ENREGISTRÉ ICI
      });
    } else {
      // Si le compte existe déjà, on met juste à jour le token
      await _updateFCMToken(user.uid);
    }
  }

  // --- REDIRECTION PAR RÔLE ---
  Future<void> _navigateUser(User user) async {
    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    
    if (doc.exists) {
      String role = doc.data()?['role'] ?? 'client';
      if (mounted) {
        if (role == 'pro' || role == 'artisan') {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const ArtisanHomePage()),
            (route) => false,
          );
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const ClientHomePage()),
            (route) => false,
          );
        }
      }
    }
  }

  // --- CONNEXION GMAIL ---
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
        await _syncSocialProfile(credential.user!);
        if (mounted) {
          await _navigateUser(credential.user!); 
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_getFriendlyErrorMessage(e)), 
        backgroundColor: Colors.red
      ));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // --- CONNEXION APPLE ---
  Future<void> _signInWithApple() async {
    setState(() => isLoading = true);
    try {
      AppleAuthProvider appleProvider = AppleAuthProvider();
      UserCredential credential;

      if (kIsWeb) {
        credential = await FirebaseAuth.instance.signInWithPopup(appleProvider);
      } else {
        credential = await FirebaseAuth.instance.signInWithProvider(appleProvider);
      }
      
      if (credential.user != null) {
        await _syncSocialProfile(credential.user!);
        if (mounted) {
          await _navigateUser(credential.user!); 
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_getFriendlyErrorMessage(e)), 
        backgroundColor: Colors.red
      ));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> validerFormulaire() async {
    if (isLoginMode) {
      await connexion();
    } else {
      await inscription();
    }
  }

  Future<void> inscription() async {
    if (nameController.text.trim().isEmpty || phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nom et téléphone requis.'), backgroundColor: Colors.red));
      return;
    }
    setState(() => isLoading = true);
    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final String anonymousPseudo = _generatePseudo();
      
      // ✅ RÉCUPÉRATION DU TOKEN LORS DE L'INSCRIPTION
      String? fcmToken = await FirebaseMessaging.instance.getToken();

      await FirebaseFirestore.instance.collection('users').doc(credential.user!.uid).set({
        'uid': credential.user!.uid,
        'email': emailController.text.trim(),
        'displayName': anonymousPseudo,
        'realName': nameController.text.trim(),
        'phone': phoneController.text.trim(),
        'role': 'client',
        'createdAt': FieldValue.serverTimestamp(),
        'address': '',
        'fcmToken': fcmToken, // ✅ ENREGISTRÉ ICI
      });
      await credential.user?.sendEmailVerification();
      if (mounted) {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const VerifyEmailPage(nextPage: ClientHomePage())));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_getFriendlyErrorMessage(e)), 
        backgroundColor: Colors.red
      ));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> connexion() async {
    setState(() => isLoading = true);
    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
      if (mounted && credential.user != null) {
        // ✅ MISE À JOUR DU TOKEN LORS DE LA CONNEXION SIMPLE
        await _updateFCMToken(credential.user!.uid);

        await credential.user!.reload();
        if (credential.user!.emailVerified == false) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const VerifyEmailPage(nextPage: const ClientHomePage())));
        } else {
          await _navigateUser(credential.user!); 
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_getFriendlyErrorMessage(e)), 
        backgroundColor: Colors.red
      ));
    } finally {
      if (mounted) setState(() => isLoading = false);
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
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              Center(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Theme.of(context).primaryColor.withOpacity(0.1), shape: BoxShape.circle), child: Icon(Icons.person_rounded, size: 40, color: Theme.of(context).primaryColor))),
              const SizedBox(height: 24),
              Text(isLoginMode ? "Bon retour !" : "Créer un compte", textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
              const SizedBox(height: 40),

              if (!isLoginMode) ...[
                TextField(controller: nameController, decoration: const InputDecoration(labelText: "Nom complet", prefixIcon: Icon(Icons.person_outline))),
                const SizedBox(height: 16),
                TextField(controller: phoneController, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: "Téléphone", prefixIcon: Icon(Icons.phone_android_outlined))),
                const SizedBox(height: 16),
              ],
              TextField(controller: emailController, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: "Email", prefixIcon: Icon(Icons.email_outlined))),
              const SizedBox(height: 16),
              TextField(controller: passwordController, obscureText: true, decoration: const InputDecoration(labelText: "Mot de passe", prefixIcon: Icon(Icons.lock_outlined))),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: isLoading ? null : validerFormulaire,
                child: isLoading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text(isLoginMode ? "SE CONNECTER" : "S'INSCRIRE"),
              ),
              
              const SizedBox(height: 32),

              Row(children: [const Expanded(child: Divider()), Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text("OU", style: GoogleFonts.inter(color: Colors.grey, fontSize: 12))), const Expanded(child: Divider())]),
              const SizedBox(height: 32),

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
                    Image.network(
                      'https://upload.wikimedia.org/wikipedia/commons/thumb/7/7e/Gmail_icon_%282020%29.svg/512px-Gmail_icon_%282020%29.svg.png', 
                      height: 18,
                    ),
                    const SizedBox(width: 12),
                    Text("Continuer avec Gmail", style: GoogleFonts.inter(color: const Color(0xFF1E293B), fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              OutlinedButton(
                onPressed: isLoading ? null : _signInWithApple,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  backgroundColor: Colors.black,
                  side: BorderSide.none,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.apple, color: Colors.white, size: 22),
                    const SizedBox(width: 12),
                    Text("Continuer avec Apple", style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),

              const SizedBox(height: 32),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text(isLoginMode ? "Pas encore de compte ?" : "Déjà un compte ?", style: GoogleFonts.inter(color: const Color(0xFF64748B))), TextButton(onPressed: () => setState(() => isLoginMode = !isLoginMode), child: Text(isLoginMode ? "S'inscrire" : "Se connecter", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)))]),
            ],
          ),
        ),
      ),
    );
  }
}