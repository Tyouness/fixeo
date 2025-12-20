import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'artisan_history.dart';
import 'profile/artisan_profile_hub.dart'; 
// NOUVEL IMPORT POUR L'ONGLET MESSAGES
import '../conversations_page.dart';

class ArtisanHomePage extends StatefulWidget { // CHANGÉ EN STATEFUL POUR LES ONGLETS
  const ArtisanHomePage({super.key});

  @override
  State<ArtisanHomePage> createState() => _ArtisanHomePageState();
}

class _ArtisanHomePageState extends State<ArtisanHomePage> {
  int _currentIndex = 0;

  // --- LES 3 ONGLETS DE L'ESPACE PRO ---
  final List<Widget> _pages = [
    const _ArtisanHomeContent(), // 1. Opportunités (ton code actuel)
    const ArtisanHistoryPage(),  // 2. Mes Chantiers
    const ConversationsPage(),   // 3. MESSAGES (Inbox centralisée)
  ];

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.secondary;

    return Scaffold(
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
          selectedItemColor: primaryColor,
          unselectedItemColor: const Color(0xFF94A3B8),
          showSelectedLabels: true,
          showUnselectedLabels: true,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.search_rounded),
              label: "Opportunités",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.assignment_outlined),
              label: "Mes Chantiers",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              label: "Messages",
            ),
          ],
        ),
      ),
    );
  }
}

// --- NOUS ISOLONS TON CODE ACTUEL ICI POUR NE PAS TOUCHER À TES LIGNES ---
class _ArtisanHomeContent extends StatelessWidget {
  const _ArtisanHomeContent();

  // Fonction pour proposer ses services (Handshake)
  Future<void> accepterChantier(BuildContext context, String demandeId) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      
      final artisanSnap = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final String nomEntreprise = artisanSnap.get('displayName') ?? "Artisan Pro";
      final double noteActuelle = (artisanSnap.get('avgRating') ?? 0.0).toDouble();

      await FirebaseFirestore.instance
          .collection('demandes')
          .doc(demandeId)
          .update({
            'status': 'proposed',
            'proposed_artisan_id': uid,
            'proposed_artisan_name': nomEntreprise,
            'proposed_artisan_rating': noteActuelle,
            'proposed_artisan_email': FirebaseAuth.instance.currentUser?.email,
          });
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Proposition envoyée ! En attente du client."),
            backgroundColor: Colors.blue,
          )
        );
      }
    } catch (e) {
      debugPrint("Erreur proposition : $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final primaryColor = Theme.of(context).colorScheme.secondary;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Icon(Icons.handyman_rounded, size: 20, color: primaryColor),
            const SizedBox(width: 8),
            Text(
              "Espace Pro", 
              style: GoogleFonts.poppins(fontSize: 16, color: const Color(0xFF1E293B), fontWeight: FontWeight.w600)
            ),
          ],
        ),
        actions: [
          // BOUTON PROFIL (Conservé pour l'accès rapide)
          IconButton(
            icon: CircleAvatar(
              radius: 14,
              backgroundColor: primaryColor.withOpacity(0.1), 
              child: Icon(Icons.person_rounded, size: 18, color: primaryColor),
            ),
            tooltip: "Mon profil",
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ArtisanProfileHub())),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Opportunités",
                  style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B)),
                ),
                Text(
                  "Offres correspondant à vos spécialités.",
                  style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF64748B)),
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
              builder: (context, userSnapshot) {
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator(color: primaryColor));
                }

                final userData = userSnapshot.data?.data() as Map<String, dynamic>?;
                final List<String> mesCategories = List<String>.from(userData?['categories'] ?? []);

                Query query = FirebaseFirestore.instance.collection('demandes')
                    .where('status', isEqualTo: 'pending')
                    .where('artisan_id', isNull: true);

                if (mesCategories.isNotEmpty) {
                  query = query.where('category', whereIn: mesCategories);
                }

                return StreamBuilder<QuerySnapshot>(
                  stream: query.snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(child: CircularProgressIndicator(color: primaryColor));
                    }
                    
                    if (snapshot.hasError) return const Center(child: Text("Erreur de connexion"));

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.assignment_turned_in_outlined, size: 60, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            Text(
                              "Aucun chantier disponible",
                              style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey.shade500),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 40),
                              child: Text(
                                mesCategories.isEmpty 
                                    ? "Revenez un peu plus tard." 
                                    : "Aucune offre dans vos spécialités (${mesCategories.join(', ')}) pour le moment.",
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(fontSize: 14, color: Colors.grey.shade400),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        var data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                        String id = snapshot.data!.docs[index].id;

                        return _ChantierCard(
                          data: data,
                          demandeId: id,
                          onAccept: () => accepterChantier(context, id),
                          accentColor: primaryColor,
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ChantierCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String demandeId;
  final VoidCallback onAccept;
  final Color accentColor;

  const _ChantierCard({
    required this.data,
    required this.demandeId,
    required this.onAccept,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.build_circle_outlined, color: accentColor, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          (data['category'] ?? 'Divers').toUpperCase(),
                          style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF64748B)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        data['title'] ?? 'Sans titre',
                        style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Client : ${data['client_email'] ?? 'Anonyme'}",
                        style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey.shade100),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              data['description'] ?? '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF475569), height: 1.5),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onAccept,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: Text(
                  "ACCEPTER LE CHANTIER",
                  style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}