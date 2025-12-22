import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

class DemandeDetailArtisan extends StatelessWidget {
  final String demandeId;
  final Map<String, dynamic> data;

  const DemandeDetailArtisan({super.key, required this.demandeId, required this.data});

  @override
  Widget build(BuildContext context) {
    final List<dynamic> imageUrls = data['images'] ?? [];
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";
    final String clientId = data['client_id'] ?? "";
    final String status = data['status'] ?? "pending";

    // ✅ Vérification : Est-ce que l'utilisateur actuel est le créateur de la demande ?
    final bool isOwner = currentUserId == clientId;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Détails de l'opportunité", 
          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        // On laisse Flutter gérer la flèche retour ici car c'est une page de détail poussée par Navigator
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- 📸 GALERIE D'IMAGES CORRIGÉE (FORMAT 16/9) ---
            if (imageUrls.isNotEmpty)
              AspectRatio(
                aspectRatio: 16 / 9, // ✅ Ratio standard pour éviter l'effet "tiré"
                child: Container(
                  color: Colors.black, // Fond noir pour combler les bords si l'image est étroite
                  child: PageView.builder(
                    itemCount: imageUrls.length,
                    itemBuilder: (context, index) => GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FullScreenImage(imageUrl: imageUrls[index]),
                        ),
                      ),
                      child: Image.network(
                        imageUrls[index],
                        fit: BoxFit.contain, // ✅ Ne déforme plus l'image
                        width: double.infinity,
                      ),
                    ),
                  ),
                ),
              )
            else
              Container(
                height: 150,
                width: double.infinity,
                color: Colors.grey.shade100,
                child: const Icon(Icons.image_not_supported_outlined, size: 50, color: Colors.grey),
              ),

            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- 🏷️ CATEGORIE & URGENCE ---
                  Row(
                    children: [
                      _buildChip(data['category'] ?? "Service", Colors.blue),
                      const SizedBox(width: 8),
                      _buildChip(data['urgency'] ?? "Normal", 
                        data['urgency'] == 'Immédiat' ? Colors.red : Colors.orange),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // --- 📝 TITRE & DESCRIPTION ---
                  Text(data['title'] ?? "Sans titre", 
                    style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Text(data['description'] ?? "Aucune description fournie.", 
                    style: GoogleFonts.inter(fontSize: 15, color: Colors.black87, height: 1.5)),
                  
                  const Divider(height: 40),

                  // --- 📍 LOCALISATION ---
                  const _SectionTitle("Lieu d'intervention"),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, color: Colors.grey, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(data['address'] ?? "Adresse non précisée", 
                        style: const TextStyle(color: Colors.black54))
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // --- ⚡ BOUTON D'ACTION CONDITIONNEL ---
      bottomNavigationBar: (isOwner || status != 'pending') 
        ? const SizedBox.shrink() // ✅ Cache le bouton si c'est le client ou si le chantier n'est plus libre
        : SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: ElevatedButton(
                onPressed: () => _accepterChantier(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text("ACCEPTER LE CHANTIER", 
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ),
    );
  }

  Widget _buildChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  Future<void> _accepterChantier(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Accepter ce chantier ?"),
        content: const Text("Le client recevra votre profil et pourra choisir de valider votre intervention."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Annuler")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text("Confirmer"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final artisanDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final artisanData = artisanDoc.data();
      final profile = artisanData?['artisan_profile'] ?? {};

      await FirebaseFirestore.instance.collection('demandes').doc(demandeId).update({
        'status': 'proposed',
        'proposed_artisan_id': user.uid,
        'proposed_artisan_pseudo': artisanData?['displayName'] ?? "Artisan Pro",
        'proposed_artisan_rating': profile['avgRating'] ?? 0.0,
        'proposedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Proposition envoyée au client !"), backgroundColor: Colors.green)
        );
        Navigator.pop(context); 
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Erreur lors de l'acceptation."), backgroundColor: Colors.red)
        );
      }
    }
  }
}

class FullScreenImage extends StatelessWidget {
  final String imageUrl;
  const FullScreenImage({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)),
      body: Center(
        child: InteractiveViewer(
          panEnabled: true,
          minScale: 0.5,
          maxScale: 4.0,
          child: Image.network(imageUrl, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(title, 
        style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey.shade800)),
    );
  }
}