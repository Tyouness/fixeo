import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'artisan_detail_view.dart';
// AJOUT DE L'IMPORT POUR LE CHAT
import '../chat_page.dart';

class ClientHistoryPage extends StatelessWidget {
  const ClientHistoryPage({super.key});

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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  // --- 2. LOGIQUE HANDSHAKE (ACCEPTER/REFUSER) ---
  Future<void> gererProposition(BuildContext context, String id, bool accepter) async {
    try {
      if (accepter) {
        // Le client accepte l'artisan
        DocumentSnapshot snap = await FirebaseFirestore.instance.collection('demandes').doc(id).get();
        String proposedId = snap.get('proposed_artisan_id');
        // On récupère l'email pour la messagerie
        String proposedEmail = snap.get('proposed_artisan_email') ?? "";

        await FirebaseFirestore.instance.collection('demandes').doc(id).update({
          'status': 'accepted',
          'artisan_id': proposedId, // L'artisan est officiellement assigné
          'artisan_email': proposedEmail, // Sauvegardé pour le chat
        });
      } else {
        // Le client refuse : on remet en ligne pour les autres
        await FirebaseFirestore.instance.collection('demandes').doc(id).update({
          'status': 'pending',
          'proposed_artisan_id': null,
          'proposed_artisan_email': null,
          'proposed_artisan_name': null,    // Nettoyage ajouté
          'proposed_artisan_rating': null,  // Nettoyage ajouté
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur : $e")));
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
                        // 1. Récupérer la demande
                        DocumentReference demandeRef = FirebaseFirestore.instance.collection('demandes').doc(demandeId);
                        DocumentSnapshot demandeSnap = await transaction.get(demandeRef);
                        String artisanId = demandeSnap.get('artisan_id');

                        // 2. Récupérer le profil de l'artisan
                        DocumentReference artisanRef = FirebaseFirestore.instance.collection('users').doc(artisanId);
                        DocumentSnapshot artisanSnap = await transaction.get(artisanRef);

                        // 3. CALCUL DES NOUVELLES STATS
                        int oldCount = artisanSnap.get('ratingCount') ?? 0;
                        double oldAvg = (artisanSnap.get('avgRating') ?? 0.0).toDouble();
                        int oldJobs = artisanSnap.get('jobsCompleted') ?? 0;

                        int newCount = oldCount + 1;
                        double newAvg = ((oldAvg * oldCount) + noteSelectionnee) / newCount;

                        // 4. MISES À JOUR ATOMIQUES
                        transaction.update(demandeRef, {
                          'rating': noteSelectionnee,
                          'review': avisController.text,
                          'isRated': true,
                        });

                        transaction.update(artisanRef, {
                          'avgRating': newAvg,
                          'ratingCount': newCount,
                          'jobsCompleted': oldJobs + 1,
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
          leading: const BackButton(color: Colors.black),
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
    final uid = FirebaseAuth.instance.currentUser?.uid;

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
          debugPrint("DEBUG FIRESTORE ERROR: ${snapshot.error}"); 
          return Center(child: Text("Erreur réelle : ${snapshot.error}"));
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
            
            // --- RECUPERATION DU NOM ET DE LA NOTE ---
            final proposedName = data['proposed_artisan_name'] ?? "Artisan Pro";
            final proposedRating = (data['proposed_artisan_rating'] ?? 0.0).toDouble();
            final proposedId = data['proposed_artisan_id']; 
            final artisanEmail = data['proposed_artisan_email'] ?? data['artisan_email'] ?? "Artisan";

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

            return Card(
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
                            // --- BOUTON MESSAGERIE ---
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
                                        emailDestinataire: artisanEmail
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

                    // --- BLOC HANDSHAKE : CLIQUEZ POUR VOIR LE PROFIL ---
                    if (status == 'proposed') ...[
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: () {
                          if (proposedId != null) {
                            Navigator.push(
                              context, 
                              MaterialPageRoute(builder: (_) => ArtisanDetailView(artisanId: proposedId))
                            );
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.blue.shade100),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Colors.blue.shade100,
                                    child: const Icon(Icons.business, color: Colors.blue, size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(proposedName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        Row(
                                          children: [
                                            const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                                            Text(
                                              " ${proposedRating.toStringAsFixed(1)} / 5", 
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
                            ],
                          ),
                        ),
                      ),
                    ],

                    if (status == 'pending')
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => onSupprimer(context, id),
                          icon: const Icon(Icons.close, color: Colors.red, size: 16),
                          label: const Text("Annuler", style: TextStyle(color: Colors.red)),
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
            );
          },
        );
      },
    );
  }
}