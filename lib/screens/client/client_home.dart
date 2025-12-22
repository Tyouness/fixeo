import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Nécessaire pour le rôle
import 'package:google_fonts/google_fonts.dart';

// --- IMPORT DES CONSTANTES ---
import '../../constants/categories.dart'; 

// Imports vers vos autres pages
import 'client_add_demande.dart';
import 'client_history.dart';
import 'profile/client_profile_hub.dart'; 
import '../conversations_page.dart';
import '../artisan/artisan_home.dart'; // ✅ IMPORT POUR LE RETOUR PRO

class ClientHomePage extends StatefulWidget { 
  const ClientHomePage({super.key});

  @override
  State<ClientHomePage> createState() => _ClientHomePageState();
}

class _ClientHomePageState extends State<ClientHomePage> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const _HomeContent(),        
    const ClientHistoryPage(),   
    const ConversationsPage(),   
  ];

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      // --- ✅ AJOUT DU DRAWER (ACCESSIBLE PARTOUT) ---
      drawer: Drawer(
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
          builder: (context, snapshot) {
            String role = 'client';
            if (snapshot.hasData && snapshot.data!.exists) {
              var userData = snapshot.data!.data() as Map<String, dynamic>?;
              role = userData?['role'] ?? 'client';
            }

            return Column(
              children: [
                DrawerHeader(
                  decoration: BoxDecoration(color: Theme.of(context).primaryColor),
                  child: Center(
                    child: Text(
                      'Menu Client',
                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.home_outlined),
                  title: const Text('Accueil'),
                  onTap: () => Navigator.pop(context),
                ),
                
                // --- 🚀 BOUTON RÉSERVÉ AUX ARTISANS ---
                if (role == 'artisan') ...[
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.engineering_outlined, color: Colors.orange),
                    title: const Text('Retour à l\'Espace Pro'),
                    subtitle: const Text('Reprendre mon activité d\'artisan'),
                    onTap: () {
                      Navigator.pop(context); // Fermer le menu
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (context) => const ArtisanHomePage()),
                        (route) => false,
                      );
                    },
                  ),
                ],

                const Spacer(),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text('Déconnexion'),
                  onTap: () async {
                    await FirebaseAuth.instance.signOut();
                    if (mounted) Navigator.pushReplacementNamed(context, '/login');
                  },
                ),
                const SizedBox(height: 20),
              ],
            );
          }
        ),
      ),
      body: _pages[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -2))
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          selectedItemColor: Theme.of(context).primaryColor,
          unselectedItemColor: const Color(0xFF94A3B8),
          showSelectedLabels: true,
          showUnselectedLabels: true,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: "Accueil",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.assignment_rounded),
              label: "Mes Demandes",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_rounded),
              label: "Messages",
            ),
          ],
        ),
      ),
    );
  }
}

// --- CONTENU DE L'ACCUEIL ---
class _HomeContent extends StatelessWidget {
  const _HomeContent();

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final String pseudo = user?.email?.split('@')[0] ?? "Client";

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        // ✅ J'ai enlevé automaticallyImplyLeading: false pour que l'icône menu (hamburger) s'affiche
        title: Row(
          children: [
            Icon(Icons.location_on, size: 18, color: Theme.of(context).primaryColor),
            const SizedBox(width: 8),
            Text(
              "Mon Domicile",
              style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF64748B), fontWeight: FontWeight.w500),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: CircleAvatar(
              radius: 14,
              backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
              child: Icon(Icons.person_rounded, size: 18, color: Theme.of(context).primaryColor),
            ),
            tooltip: "Mon profil",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ClientProfileHub()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Bonjour, $pseudo 👋",
              style: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B)),
            ),
            const SizedBox(height: 8),
            Text(
              "Besoin d'un coup de main aujourd'hui ?",
              style: GoogleFonts.inter(fontSize: 16, color: const Color(0xFF64748B)),
            ),
            
            const SizedBox(height: 32),

            InkWell(
              onTap: () => _goToForm(context),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 5)),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, color: Theme.of(context).primaryColor, size: 28),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Quel est votre problème ?",
                          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B)),
                        ),
                        Text(
                          "Fuite, panne, travaux...",
                          style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF94A3B8)),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.arrow_forward_rounded, color: Theme.of(context).primaryColor, size: 20),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),

            Text(
              "Services populaires",
              style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B)),
            ),
            const SizedBox(height: 16),
            
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              crossAxisSpacing: 15,
              mainAxisSpacing: 15,
              children: [
                _ServiceCard(
                  icon: Icons.water_drop_rounded, 
                  label: "Plomberie", 
                  color: Colors.blue, 
                  onTap: () => _goToForm(context, FixeoCategories.plomberie),
                ),
                _ServiceCard(
                  icon: Icons.bolt_rounded, 
                  label: "Électricité", 
                  color: Colors.orange, 
                  onTap: () => _goToForm(context, FixeoCategories.electricite),
                ),
                _ServiceCard(
                  icon: Icons.vpn_key_rounded, 
                  label: "Serrurerie", 
                  color: Colors.grey, 
                  onTap: () => _goToForm(context, FixeoCategories.serrurerie),
                ),
                _ServiceCard(
                  icon: Icons.format_paint_rounded, 
                  label: "Peinture", 
                  color: Colors.purple, 
                  onTap: () => _goToForm(context, FixeoCategories.peinture),
                ),
                _ServiceCard(
                  icon: Icons.grass_rounded, 
                  label: "Jardinage", 
                  color: Colors.green, 
                  onTap: () => _goToForm(context, FixeoCategories.jardinage),
                ),
                _ServiceCard(
                  icon: Icons.more_horiz_rounded, 
                  label: "Autre", 
                  color: Colors.blueGrey, 
                  onTap: () => _goToForm(context), 
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _goToForm(BuildContext context, [String? category]) {
    Navigator.push(
      context, 
      MaterialPageRoute(
        builder: (context) => ClientAddDemandePage(preselectedCategory: category),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ServiceCard({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 12),
            Text(label, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: const Color(0xFF475569))),
          ],
        ),
      ),
    );
  }
}