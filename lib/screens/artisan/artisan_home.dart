import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'artisan_history.dart';
import 'profile/artisan_profile_hub.dart'; 
import 'demande_detail_artisan.dart'; // Si les deux fichiers sont dans le même dossier
import '../client/client_home.dart'; 
import '../client/client_login.dart'; // ✅ AJOUT DE L'IMPORT POUR LA DÉCONNEXION
import '../conversations_page.dart';
// ✅ IMPORT DE LA SOURCE DE LA PAGE D'ACCUEIL
import '../../main.dart'; 

class ArtisanHomePage extends StatefulWidget {
  const ArtisanHomePage({super.key});

  @override
  State<ArtisanHomePage> createState() => _ArtisanHomePageState();
}

class _ArtisanHomePageState extends State<ArtisanHomePage> {
  int _currentIndex = 0;

  final List<String> _titles = [
    "Espace Pro",
    "Mes Chantiers",
    "Messages",
  ];

  final List<Widget> _pages = [
    const _ArtisanHomeContent(), 
    const ArtisanHistoryPage(),  
    const ConversationsPage(),   
  ];

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.secondary;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        // ✅ ON SUPPRIME "automaticallyImplyLeading: false"
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryColor),
        title: Row(
          children: [
            Icon(Icons.handyman_rounded, size: 20, color: primaryColor),
            const SizedBox(width: 8),
            Text(
              _titles[_currentIndex], 
              style: GoogleFonts.poppins(fontSize: 16, color: const Color(0xFF1E293B), fontWeight: FontWeight.w600)
            ),
          ],
        ),
        actions: [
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

      drawer: Drawer(
        child: Column(
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: primaryColor),
              child: Center(
                child: Text(
                  'Menu Professionnel',
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text('Tableau de bord Pro'),
              onTap: () => Navigator.pop(context),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.person_search_outlined, color: Colors.blue),
              title: const Text('Besoin d\'un dépannage ?'),
              subtitle: const Text('Passer en mode client'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ClientHomePage()),
                );
              },
            ),
            const Spacer(),
            // --- ✅ CORRECTION DE LA DÉCONNEXION ---
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Déconnexion'),
              onTap: () async {
                // 1. On ferme le Drawer d'abord pour libérer le contexte
                Navigator.pop(context); 
                
                // 2. On déconnecte de Firebase
                await FirebaseAuth.instance.signOut();
                
                // 3. On redirige vers la page d'accueil (image_b4fb05.png)
                if (mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    // ✅ UTILISATION DE LA CLASSE RÉELLE FixeoAppHome
                    MaterialPageRoute(builder: (context) => const FixeoAppHome()), 
                    (route) => false,
                  );
                }
              },
            ),
            const SizedBox(height: 20),
          ],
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

class _ArtisanHomeContent extends StatelessWidget {
  const _ArtisanHomeContent();

  Future<void> accepterChantier(BuildContext context, String demandeId) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final artisanSnap = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final userData = artisanSnap.data();
      
      final String nomEntreprise = userData?['displayName'] ?? "Artisan Pro";
      final double noteActuelle = (userData?['artisan_profile']?['avgRating'] ?? 0.0).toDouble();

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

    return Column(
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
                
                final List<String> mesCategories = List<String>.from(
                  userData?['artisan_profile']?['categories'] ?? []
                );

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
                                    ? "Veuillez configurer vos spécialités dans votre profil." 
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

                        // ✅ RENDRE LA CARTE CLIQUABLE VERS LES DÉTAILS
                        return InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DemandeDetailArtisan(demandeId: id, data: data),
                              ),
                            );
                          },
                          child: _ChantierCard(
                            data: data,
                            demandeId: id,
                            onAccept: () => accepterChantier(context, id),
                            accentColor: primaryColor,
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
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
    // ✅ RÉCUPÉRATION DE LA PREMIÈRE IMAGE (Si elle existe)
    final List<dynamic> images = data['images'] ?? [];
    final String? firstImageUrl = images.isNotEmpty ? images.first : null;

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
                // --- ✅ AFFICHAGE IMAGE OU ICÔNE ---
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    image: firstImageUrl != null 
                        ? DecorationImage(image: NetworkImage(firstImageUrl), fit: BoxFit.cover)
                        : null,
                  ),
                  child: firstImageUrl == null 
                      ? Icon(Icons.build_circle_outlined, color: accentColor, size: 24)
                      : null,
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
                        "Client : ${data['client_pseudo'] ?? 'Anonyme'}",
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
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: onAccept,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: Text(
                      "POSTULER DIRECTEMENT",
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // ✅ INDICATION VISUELLE QUE L'ON PEUT VOIR PLUS
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}