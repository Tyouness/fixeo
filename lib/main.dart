import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';

// --- IMPORTS ---
import 'screens/client/client_login.dart';
import 'screens/artisan/artisan_login.dart';
import 'splash_screen.dart';
// TODO: Ajustez cet import vers votre vrai fichier de Chat
// import 'screens/chat_page.dart'; 

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("Notification reçue en arrière-plan : ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(const FixeoApp());
}

class FixeoApp extends StatelessWidget {
  const FixeoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fixeo',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF007AFF),
          primary: const Color(0xFF007AFF),
          secondary: const Color(0xFFFF9500),
          surface: Colors.white,
          onSurface: const Color(0xFF1D1D1F),
        ),
        textTheme: TextTheme(
          displayLarge: GoogleFonts.poppins(
            fontSize: 40,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.5,
            color: const Color(0xFF1D1D1F),
          ),
          bodyLarge: GoogleFonts.inter(
            fontSize: 18,
            color: const Color(0xFF86868B),
            height: 1.5,
          ),
          titleLarge: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: const Color(0xFF1D1D1F),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: Color(0xFF1D1D1F)),
          scrolledUnderElevation: 0,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class FixeoAppHome extends StatefulWidget {
  const FixeoAppHome({super.key});

  @override
  State<FixeoAppHome> createState() => _FixeoAppHomeState();
}

class _FixeoAppHomeState extends State<FixeoAppHome> {
  
  @override
  void initState() {
    super.initState();
    _setupNotifications();
  }

  // ✅ LOGIQUE DE REDIRECTION (CLIC SUR NOTIFICATION)
  void _handleNotificationClick(RemoteMessage message) {
    if (message.data['type'] == 'chat') {
      String? demandeId = message.data['demandeId'];
      
      if (demandeId != null && mounted) {
        // ICI : Remplacez par votre navigation vers le chat
        print("Navigation vers le chat pour la demande : $demandeId");
        
        /* Exemple de navigation :
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatPage(demandeId: demandeId),
          ),
        );
        */
      }
    }
  }

  void _setupNotifications() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // 1. Gérer le clic quand l'app est en ARRIÈRE-PLAN
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationClick(message);
    });

    // 2. Gérer le clic quand l'app était COMPLÈTEMENT FERMÉE
    messaging.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        _handleNotificationClick(message);
      }
    });

    // 3. Écouter les messages quand l'application est OUVERTE (Foreground)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.notification != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "${message.notification!.title}: ${message.notification!.body}",
                style: GoogleFonts.inter(fontWeight: FontWeight.w500),
              ),
              backgroundColor: const Color(0xFF1D1D1F),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              action: SnackBarAction(
                label: "VOIR",
                textColor: Colors.blue,
                onPressed: () => _handleNotificationClick(message),
              ),
            ),
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30.0, vertical: 40.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 40),
                Icon(
                  Icons.build_circle_outlined,
                  size: 50,
                  color: primary,
                ),
                const SizedBox(height: 20),
                Text(
                  'Bienvenue\nsur Fixeo.',
                  textAlign: TextAlign.left,
                  style: Theme.of(context).textTheme.displayLarge,
                ),
                const SizedBox(height: 15),
                Text(
                  'L\'excellence pour vos travaux.\nSimple. Rapide. Vérifié.',
                  textAlign: TextAlign.left,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 60),
                _HeroAppleCard(
                  title: "Espace Client",
                  subtitle: "Trouver un artisan de confiance.",
                  icon: Icons.person_rounded,
                  color: primary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ClientLoginPage()),
                  ),
                ),
                const SizedBox(height: 25),
                _HeroAppleCard(
                  title: "Espace Artisan",
                  subtitle: "Accéder aux demandes de chantiers.",
                  icon: Icons.handyman_rounded,
                  color: Theme.of(context).colorScheme.secondary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ArtisanLoginPage()),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroAppleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _HeroAppleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 30,
              offset: const Offset(0, 10),
              spreadRadius: 0,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 50, color: color),
            const SizedBox(height: 20),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerRight,
              child: Icon(
                Icons.arrow_forward_rounded,
                color: color.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}