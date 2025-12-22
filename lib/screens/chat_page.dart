import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_functions/cloud_functions.dart';

// --- CLASSE DE SÉCURITÉ SENTINEL (PRÉ-FILTRE UX) ---
class Sentinel {
  static const Map<String, String> _wordToDigit = {
    'zero': '0', 'un': '1', 'deux': '2', 'trois': '3', 'quatre': '4', 'cinq': '5',
    'six': '6', 'sept': '7', 'huit': '8', 'neuf': '9', 'dix': '0', 'onze': '1',
    'douze': '2', 'treize': '3', 'quatorze': '4', 'quinze': '5', 'seize': '6'
  };

  static String normalize(String text) {
    String output = text.toLowerCase();
    
    var withDia = 'àáâãäåèéêëìíîïòóôõöùúûüñç';
    var withoutDia = 'aaaaaaeeeeiiiiooooouuuunc';
    for (int i = 0; i < withDia.length; i++) {
      output = output.replaceAll(withDia[i], withoutDia[i]);
    }

    _wordToDigit.forEach((word, digit) => output = output.replaceAll(word, digit));
    output = output.replaceAll(RegExp(r'[^a-z0-9]'), '');
    
    return output;
  }

  static bool isForbidden(String rawText) {
    final clean = normalize(rawText);

    if (RegExp(r'\d{8,}').hasMatch(clean)) return true;
    if (rawText.contains('@') || rawText.contains('[at]') || (clean.contains('at') && clean.contains('com'))) return true;

    if (clean.contains('http') || clean.contains('www') || clean.contains('bitly')) return true;
    final apps = ['whatsapp', 'telegram', 'signal', 'messenger', 'insta', 'snap', 'discord', 'facebook'];
    for (var app in apps) { if (clean.contains(app)) return true; }

    final pay = ['cash', 'liquide', 'especes', 'aublack', 'horsappli', 'paypal', 'lydia', 'revolut', 'virement', 'rib', 'iban'];
    for (var word in pay) { if (clean.contains(word)) return true; }

    return false;
  }
}

class ChatPage extends StatefulWidget {
  final String demandeId;
  final String titreChantier;
  final String emailDestinataire; // Contient désormais le pseudo anonyme

  const ChatPage({
    super.key, 
    required this.demandeId, 
    required this.titreChantier, 
    required this.emailDestinataire
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _chatFocusNode = FocusNode();
  final userId = FirebaseAuth.instance.currentUser?.uid;
  bool _isSending = false;

  // --- 🛡️ GESTIONNAIRE D'ERREURS SIMPLIFIÉ ---
  String _getFriendlyErrorMessage(dynamic e) {
    debugPrint("Erreur Chat: $e");
    return "Impossible d'envoyer le message. Vérifiez votre connexion internet.";
  }

  void _envoyerMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    if (Sentinel.isForbidden(text)) {
      _showSecurityAlert();
      return;
    }

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('sendMessage')
          .call({
        'demandeId': widget.demandeId,
        'text': text,
      });

      if (result.data['status'] == 'blocked') {
        _showSecurityAlert();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_getFriendlyErrorMessage(e)), 
            backgroundColor: Colors.red
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
      _chatFocusNode.requestFocus();
    }
  }

  void _showSecurityAlert() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("⚠️ Message bloqué.\nLes échanges de coordonnées et paiements hors appli sont interdits pour votre sécurité."),
        backgroundColor: Colors.redAccent,
        duration: Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.titreChantier, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            // ✅ Affiche désormais le pseudo anonyme au lieu de l'email
            Text(widget.emailDestinataire, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('demandes')
                  .doc(widget.demandeId)
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text("Erreur de chargement des messages."));
                }
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                
                final messages = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index].data() as Map<String, dynamic>;
                    final isMe = msg['senderId'] == userId;

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isMe ? const Color(0xFF007AFF) : const Color(0xFFF2F2F7),
                          borderRadius: BorderRadius.circular(18).copyWith(
                            bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(18),
                            bottomLeft: isMe ? const Radius.circular(18) : const Radius.circular(0),
                          ),
                        ),
                        child: Text(
                          msg['text'] ?? '',
                          style: TextStyle(
                            color: isMe ? Colors.white : Colors.black, 
                            fontSize: 15,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: RawKeyboardListener(
                    focusNode: FocusNode(),
                    onKey: (RawKeyEvent event) {
                      if (event is RawKeyDownEvent && 
                          event.logicalKey == LogicalKeyboardKey.enter && 
                          !event.isShiftPressed) {
                        _envoyerMessage();
                      }
                    },
                    child: TextField(
                      controller: _messageController,
                      focusNode: _chatFocusNode,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _envoyerMessage(),
                      decoration: InputDecoration(
                        hintText: "Écrivez votre message...",
                        filled: true,
                        fillColor: const Color(0xFFF2F2F7),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _isSending ? null : _envoyerMessage,
                  icon: _isSending 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send_rounded, color: Color(0xFF007AFF)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}