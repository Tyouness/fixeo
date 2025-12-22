import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'artisan_detail_view.dart';
// ✅ IMPORT DE LA PAGE DE DÉTAIL COMMUNE
import '../artisan/demande_detail_artisan.dart'; 
import '../chat_page.dart';
import 'client_add_demande.dart'; 

class ClientHistoryPage extends StatelessWidget {
  const ClientHistoryPage({super.key});

  // --- 🛡️ GESTIONNAIRE D'ERREURS SIMPLIFIÉ ---
  String _getFriendlyErrorMessage(dynamic e) {
    debugPrint("Erreur technique : $e");
    return "Une erreur est survenue. Vérifiez votre connexion et réessayez.";
  }

  // --- 1. LOGIQUE PAIEMENT SIMULÉ ---
  Future<void> payerPrestation(BuildContext context, String id, String montant) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      
      await Future.delayed(const Duration(seconds: 2)); 
      
      if (context.mounted) Navigator.pop(context);

      await FirebaseFirestore.instance.collection('demandes').doc(id).update({
        'status': 'paid',
        'paidAt': FieldValue.serverTimestamp(),
        'amountPaid': montant,
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Paiement validé avec succès !"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (context.mounted) Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_getFriendlyErrorMessage(e))));
    }
  }

  // --- 2. LOGIQUE HANDSHAKE (ACCEPTER/REFUSER) ---
  Future<void> gererProposition(BuildContext context, String id, bool accepter) async {
    try {
      if (accepter) {
        DocumentSnapshot snap = await FirebaseFirestore.instance.collection('demandes').doc(id).get();
        String proposedId = snap.get('proposed_artisan_id');
        String proposedPseudo = snap.get('proposed_artisan_pseudo') ?? snap.get('proposed_artisan_name') ?? "Artisan";

        await FirebaseFirestore.instance.collection('demandes').doc(id).update({
          'status': 'accepted',
          'artisan_id': proposedId, 
          'artisan_pseudo': proposedPseudo, 
        });
      } else {
        await FirebaseFirestore.instance.collection('demandes').doc(id).update({
          'status': 'pending',
          'proposed_artisan_id': null,
          'proposed_artisan_pseudo': null,
          'proposed_artisan_name': null,    
          'proposed_artisan_rating': null,  
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_getFriendlyErrorMessage(e))));
    }
  }

  // --- 3. LOGIQUE NOTATION PRO (AVEC TRANSACTION) ---
  Future<void> noterArtisan(BuildContext context, String demandeId) async {
    int noteSelectionnee = 0;
    final avisController = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text("Notez l'intervention", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Votre avis mettra à jour le profil de l'artisan.", style: GoogleFonts.inter(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        onPressed: () => setState(() => noteSelectionnee = index + 1),
                        icon: Icon(
                          index < noteSelectionnee ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: Colors.amber, size: 32
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: avisController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: "Commentaire...",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true, fillColor: Colors.grey.shade50
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
                ElevatedButton(
                  onPressed: () async {
                    if (noteSelectionnee == 0) return;
                    
                    try {
                      await FirebaseFirestore.instance.runTransaction((transaction) async {
                        DocumentReference demandeRef = FirebaseFirestore.instance.collection('demandes').doc(demandeId);
                        DocumentSnapshot demandeSnap = await transaction.get(demandeRef);
                        String artisanId = demandeSnap.get('artisan_id');

                        DocumentReference artisanRef = FirebaseFirestore.instance.collection('users').doc(artisanId);
                        DocumentSnapshot artisanSnap = await transaction.get(artisanRef);

                        Map<String, dynamic> data = artisanSnap.data() as Map<String, dynamic>;
                        Map<String, dynamic> profile = data['artisan_profile'] ?? {};

                        int oldCount = profile['ratingCount'] ?? 0;
                        double oldAvg = (profile['avgRating'] ?? 0.0).toDouble();
                        int oldJobs = profile['jobsCompleted'] ?? 0;

                        int newCount = oldCount + 1;
                        double newAvg = ((oldAvg * oldCount) + noteSelectionnee) / newCount;

                        transaction.update(demandeRef, {
                          'rating': noteSelectionnee,
                          'review': avisController.text,
                          'isRated': true,
                        });

                        transaction.update(artisanRef, {
                          'artisan_profile.avgRating': newAvg,
                          'artisan_profile.ratingCount': newCount,
                          'artisan_profile.jobsCompleted': oldJobs + 1,
                        });
                      });

                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Merci ! Profil artisan mis à jour."), backgroundColor: Colors.green)
                        );
                      }
                    } catch (e) {
                      debugPrint("Erreur transaction notation : $e");
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                  child: const Text("Envoyer"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- 4. LOGIQUE ANNULATION ---
  Future<void> supprimerDemande(BuildContext context, String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Annuler la demande ?"),
        content: const Text("Cette action est irréversible."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Non")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Oui, annuler", style: TextStyle(color: Colors.red))),
        ],
      )
    );

    if (confirm == true) {
      await FirebaseFirestore.instance.collection('demandes').doc(id).update({'status': 'canceled'});
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          title: Text("Mes Demandes", style: GoogleFonts.poppins(color: const Color(0xFF1E293B), fontWeight: FontWeight.w600)),
          backgroundColor: Colors.white,
          elevation: 0,
          automaticallyImplyLeading: false, 
          bottom: const TabBar(
            labelColor: Color(0xFF007AFF),
            unselectedLabelColor: Colors.grey,
            indicatorColor: Color(0xFF007AFF),
            tabs: [
              Tab(text: "En cours"),
              Tab(text: "Terminées"),
              Tab(text: "Annulées"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _DemandeList(
              statuses: const ['pending', 'proposed', 'accepted'], 
              onPayer: payerPrestation, 
              onNoter: noterArtisan, 
              onSupprimer: supprimerDemande,
              onGererProposition: gererProposition,
            ),
            _DemandeList(
              statuses: const ['completed', 'paid'], 
              onPayer: payerPrestation, 
              onNoter: noterArtisan, 
              onSupprimer: supprimerDemande,
              onGererProposition: gererProposition,
            ),
            _DemandeList(
              statuses: const ['canceled'], 
              onPayer: payerPrestation, 
              onNoter: noterArtisan, 
              onSupprimer: supprimerDemande,
              onGererProposition: gererProposition,
            ),
          ],
        ),
      ),
    );
  }
}

// --- LE WIDGET DE LISTE ---
class _DemandeList extends StatelessWidget {
  final List<String> statuses;
  final Function(BuildContext, String, String) onPayer;
  final Function(BuildContext, String) onNoter;
  final Function(BuildContext, String) onSupprimer;
  final Function(BuildContext, String, bool) onGererProposition; 

  const _DemandeList({
    required this.statuses, 
    required this.onPayer, 
    required this.onNoter, 
    required this.onSupprimer,
    required this.onGererProposition, 
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text("Utilisateur non connecté."));
    final uid = user.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('demandes')
          .where('client_id', isEqualTo: uid)
          .where('status', whereIn: statuses)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        
        if (snapshot.hasError) {
          debugPrint("ERREUR STREAM: ${snapshot.error}");
          return const Center(child: Text("Impossible de charger vos demandes.", style: TextStyle(color: Colors.grey)));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("Aucune demande ici.", style: TextStyle(color: Colors.grey)));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final id = doc.id;

            final status = data['status'] ?? 'pending';
            final rapport = data['completionReport']; 
            final isRated = data['isRated'] ?? false;
            
            // ✅ RÉCUPÉRATION DES IMAGES
            final List<dynamic> imageUrls = data['images'] ?? [];
            
            final artisanPseudo = data['proposed_artisan_pseudo'] ?? data['artisan_pseudo'] ?? "Artisan Pro";
            final artisanRating = (data['proposed_artisan_rating'] ?? data['artisan_rating'] ?? 0.0).toDouble();
            final artisanId = data['proposed_artisan_id'] ?? data['artisan_id'];

            String labelStatut = "EN ATTENTE";
            Color bColor = Colors.grey.shade100;
            Color tColor = Colors.grey;

            if (status == 'proposed') {
              labelStatut = "PROPOSITION REÇUE";
              bColor = Colors.blue.shade50;
              tColor = Colors.blue;
            } else if (status == 'accepted') {
              labelStatut = "ARTISAN EN ROUTE";
              bColor = Colors.orange.shade50;
              tColor = Colors.orange;
            } else if (status == 'completed') {
              labelStatut = "À RÉGLER";
              bColor = Colors.purple.shade50;
              tColor = Colors.purple;
            } else if (status == 'paid') {
              labelStatut = "TERMINÉ";
              bColor = Colors.green.shade50;
              tColor = Colors.green;
            } else if (status == 'canceled') {
              labelStatut = "ANNULÉ";
              bColor = Colors.red.shade50;
              tColor = Colors.red;
            }

            // ✅ ON REND TOUTE LA CARTE CLIQUABLE
            return InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DemandeDetailArtisan(demandeId: id, data: data),
                  ),
                );
              },
              child: Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16), 
                  side: BorderSide(color: Colors.grey.shade200)
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(data['category'] ?? 'Service', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                          Row(
                            children: [
                              if (status == 'proposed' || status == 'accepted')
                                IconButton(
                                  icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.blue, size: 20),
                                  onPressed: () {
                                    Navigator.push(
                                      context, 
                                      MaterialPageRoute(
                                        builder: (_) => ChatPage(
                                          demandeId: id, 
                                          titreChantier: data['title'] ?? 'Chat', 
                                          emailDestinataire: artisanPseudo
                                        )
                                      )
                                    );
                                  },
                                ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: bColor, borderRadius: BorderRadius.circular(8)),
                                child: Text(labelStatut, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: tColor)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(data['title'] ?? 'Sans titre', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)),

                      // ✅ AFFICHAGE DES IMAGES SOUS LE TITRE
                      if (imageUrls.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 80,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: imageUrls.length,
                            itemBuilder: (context, i) => Container(
                              margin: const EdgeInsets.only(right: 8),
                              width: 80,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                image: DecorationImage(
                                  image: NetworkImage(imageUrls[i]), 
                                  fit: BoxFit.cover
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],

                      if (status == 'proposed' || status == 'accepted') ...[
                        const SizedBox(height: 16),
                        InkWell(
                          onTap: () {
                            if (artisanId != null) {
                              Navigator.push(
                                context, 
                                MaterialPageRoute(builder: (_) => ArtisanDetailView(artisanId: artisanId))
                              );
                            }
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blue.shade100),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: Colors.blue.shade100,
                                      child: const Icon(Icons.handyman_rounded, color: Colors.blue, size: 20),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(artisanPseudo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                          Row(
                                            children: [
                                              const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                                              Text(
                                                " ${artisanRating.toStringAsFixed(1)} / 5", 
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)
                                              ),
                                              const Spacer(),
                                              const Text(
                                                "Voir profil >", 
                                                style: TextStyle(color: Colors.blue, fontSize: 11, fontWeight: FontWeight.bold)
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (status == 'proposed') ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: () => onGererProposition(context, id, true),
                                          style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, elevation: 0),
                                          child: const Text("ACCEPTER"),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () => onGererProposition(context, id, false),
                                          style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), foregroundColor: Colors.red),
                                          child: const Text("REFUSER"),
                                        ),
                                      ),
                                    ],
                                  )
                                ]
                              ],
                            ),
                          ),
                        ),
                      ],

                      if (status == 'pending')
                        Align(
                          alignment: Alignment.centerRight,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ClientAddDemandePage(
                                        idDemande: id,          
                                        demandeExistante: data, 
                                      )
                                    )
                                  );
                                },
                                icon: const Icon(Icons.edit, size: 16),
                                label: const Text("Modifier"),
                              ),
                              TextButton.icon(
                                onPressed: () => onSupprimer(context, id),
                                icon: const Icon(Icons.close, color: Colors.red, size: 16),
                                label: const Text("Annuler", style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                        ),
                      
                      if (rapport != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity, padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
                          child: Text("Rapport artisan : $rapport", style: const TextStyle(fontSize: 13, color: Colors.black87)),
                        ),
                      ],

                      if (status == 'completed') ...[
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => onPayer(context, id, "50.00"),
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF635BFF), foregroundColor: Colors.white),
                            child: const Text("RÉGLER LA PRESTATION (50€)"),
                          ),
                        ),
                      ] else if (status == 'paid' && !isRated) ...[
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => onNoter(context, id),
                            child: const Text("NOTER L'ARTISAN"),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}