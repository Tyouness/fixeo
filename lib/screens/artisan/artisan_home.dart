import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
// import '../../main.dart'; // Plus nécessaire si on utilise les routes directes
import 'artisan_history.dart';
// J'ai mis à jour l'import vers le nouveau profil qu'on a fait ensemble
import 'profile/artisan_profile_hub.dart'; 

class ArtisanHomePage extends StatelessWidget {
  const ArtisanHomePage({super.key});

  // Fonction pour accepter un chantier (Update Firestore)
  Future<void> accepterChantier(BuildContext context, String demandeId) async {
    try {
      await FirebaseFirestore.instance
          .collection('demandes')
          .doc(demandeId)
          .update({
            // CORRECTION 1 : On parle anglais à la DB pour matcher le client
            'status': 'accepted', 
            'artisan_id': FirebaseAuth.instance.currentUser?.uid, 
            'artisan_email': FirebaseAuth.instance.currentUser?.email,
          });
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Chantier accepté ! Retrouvez-le dans vos dossiers."),
            backgroundColor: Colors.green[600],
            behavior: SnackBarBehavior.floating,
          )
        );
      }
    } catch (e) {
      debugPrint("Erreur acceptance : $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    // On récupère la couleur Orange du thème
    final primaryColor = Theme.of(context).colorScheme.secondary;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false, // J'ai ajouté ça pour éviter la flèche retour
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
          // Bouton Mes Chantiers
          IconButton(
            icon: Icon(Icons.work_history_outlined, color: primaryColor),
            tooltip: "Mes chantiers acceptés",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ArtisanHistoryPage()),
              );
            },
          ),

          // Bouton Profil (Mis à jour vers le Hub Profil)
          IconButton(
            icon: CircleAvatar(
              radius: 14,
              backgroundColor: primaryColor.withOpacity(0.1), 
              child: Icon(Icons.person_rounded, size: 18, color: primaryColor),
            ),
            tooltip: "Mon profil",
            onPressed: () {
              // Lien vers le nouveau menu profil
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ArtisanProfileHub()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // 1. EN-TÊTE DE BIENVENUE (Ton design conservé)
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
                  "Voici les demandes disponibles autour de vous.",
                  style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF64748B)),
                ),
              ],
            ),
          ),

          // 2. LISTE DES CHANTIERS (StreamBuilder)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('demandes')
                  // CORRECTION 2 : On écoute 'status' == 'pending' (Langue du client)
                  .where('status', isEqualTo: 'pending')
                  // SÉCURITÉ AJOUTÉE : On vérifie que personne ne l'a déjà pris
                  .where('artisan_id', isNull: true) 
                  .snapshots(),
              builder: (context, snapshot) {
                // Chargement
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator(color: primaryColor));
                }
                
                // Erreur
                if (snapshot.hasError) {
                  return const Center(child: Text("Erreur de connexion"));
                }

                // Vide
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
                        Text(
                          "Revenez un peu plus tard.",
                          style: GoogleFonts.inter(fontSize: 14, color: Colors.grey.shade400),
                        ),
                      ],
                    ),
                  );
                }

                // LISTE DES CARTES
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
            ),
          ),
        ],
      ),
    );
  }
}

// WIDGET CARTE CHANTIER (Ton Design System conservé)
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
          // PARTIE HAUTE (Titre + Badge)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icône de catégorie
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.build_circle_outlined, color: accentColor, size: 24),
                ),
                const SizedBox(width: 16),
                
                // Textes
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
                          // CORRECTION 3 : 'category' (Anglais)
                          (data['category'] ?? 'Divers').toUpperCase(),
                          style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF64748B)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        // CORRECTION 4 : 'title' (Anglais)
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
          
          // SÉPARATEUR
          Divider(height: 1, color: Colors.grey.shade100),

          // PARTIE CENTRALE (Description)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              data['description'] ?? '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF475569), height: 1.5),
            ),
          ),

          // PARTIE BASSE (Bouton Action)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onAccept,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor, // Orange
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