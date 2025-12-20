import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";

admin.initializeApp();
const db = admin.firestore();

/**
 * MOTEUR DE NORMALISATION PHONÉTIQUE ET SYMBOLIQUE
 */
function absoluteNormalize(text: string): string {
  let output = text.toLowerCase()
    .normalize("NFD").replace(/[\u0300-\u036f]/g, ""); // Suppression des accents

  // Dictionnaire Phonétique Complet (Français & Obfuscation)
  const phoneticMap: { [key: string]: string } = {
    'quatrevingtdix': '9', 'quatrevingt': '8', 'soixantedix': '7', 'soixante': '6',
    'cinquante': '5', 'quarante': '4', 'trente': '3', 'vingt': '2', 'dix': '1',
    'zero': '0', 'zer0': '0', 'zirou': '0', 'ziro': '0', 'o': '0',
    'un': '1', 'hun': '1', 'une': '1', 'one': '1',
    'deux': '2', 'deu': '2', 'dieu': '2', 'two': '2',
    'trois': '3', 'troi': '3', 'twa': '3',
    'quatre': '4', 'katre': '4', 'kat': '4',
    'cinq': '5', 'sink': '5', 'cin': '5',
    'six': '6', 'sis': '6', 'siis': '6',
    'sept': '7', 'sep': '7', 'set': '7',
    'huit': '8', 'uit': '8', 'wit': '8',
    'neuf': '9', 'nef': '9', 'newf': '9',
    'arobase': '@', 'at': '@', 'point': '.', 'dot': '.'
  };

  const sortedKeys = Object.keys(phoneticMap).sort((a, b) => b.length - a.length);
  sortedKeys.forEach(key => {
    output = output.replace(new RegExp(key, 'g'), phoneticMap[key]);
  });

  // --- MODIFICATION : GESTION DES LIAISONS ET DIVISIONS ---
  const noiseWords = ['le', 'la', 'les', 'de', 'du', 'des', 'un', 'une', 'sur', 'pour', 'dans', 'avec'];
  
  return output
    .replace(/['’]/g, ' ') // Remplace l' et d' par des espaces pour diviser les mots
    .replace(/[^a-z0-9\s]/g, '') // Nettoyage de la ponctuation
    .split(/\s+/) // Découpe en mots individuels
    .filter(word => word.length > 1 && !noiseWords.includes(word)) // Filtre l, d, s et les petits mots de liaison
    .join(''); // Recolle tout pour l'analyse radicale
}

export const sendMessage = onCall({ maxInstances: 10 }, async (request) => {
  const auth = request.auth;
  if (!auth) throw new HttpsError("unauthenticated", "Connexion requise.");

  const { demandeId, text } = request.data;
  const userId = auth.uid;
  const now = admin.firestore.Timestamp.now();

  // A. RÉCUPÉRATION DE L'HISTORIQUE (Fenêtre de 2 min / 7 messages)
  const history = await db.collection("demandes").doc(demandeId).collection("messages")
    .where("senderId", "==", userId)
    .orderBy("timestamp", "desc")
    .limit(7)
    .get();

  let cumulativeText = text;
  history.docs.forEach(doc => {
    if (now.toDate().getTime() - doc.data().timestamp.toDate().getTime() < 120000) {
      cumulativeText = doc.data().text + " " + cumulativeText;
    }
  });

  const normalized = absoluteNormalize(cumulativeText);
  const currentNormalized = absoluteNormalize(text);
  const rawSpaceless = text.replace(/[^a-z0-9]/gi, '').toLowerCase();

  // B. DÉTECTION D'INTENTION (REGEX FLOUES DURCIES)
  // Ajout du joker .* pour bloquer les liaisons comme "hors l'application"
  const intentPatterns = [
    /n[uu]m.*[ée]r?o?/i, /t[ée]l.*ph?o?n?e?/i, /wh?ats?.*app/i, /c[ao]ntact/i,
    /p[ay].*p[ao]l/i, /vir.*m[ée]nt/i, /li[quu].*id/i, /esp[èe]c/i, /bl[aa]ck/i, /cash/i,
    /h[o0]rs.*app/i, /h[o0]rs.*plat/i, /annul.*app/i, /app?ell?.*moi/i, /r[ée]v[o0]l/i, 
    /lydi[aa]/i, /inst[aa]/i, /s[ee]nap/i, /t[ee]l[ee]g/i, /f[aa]ceb/i, /m[aa]il/i, /adr[ee]ss/i
  ];

  const hasForbiddenIntent = intentPatterns.some(pattern => pattern.test(rawSpaceless) || pattern.test(currentNormalized));

  // C. DÉTECTION DE COORDONNÉES
  const isSuspect = 
    /\d{8,}/.test(normalized) || // 8 chiffres cumulés
    /at.*com|at.*fr|arobase/.test(currentNormalized) || // Emails
    /http|www|bitly/.test(currentNormalized) || // Liens
    /(0|zero|o)[67]/.test(normalized); // Détection spécifique des numéros FR (06/07)

  if (isSuspect || hasForbiddenIntent) {
    // Audit silencieux pour l'admin
    await db.collection("blocked_attempts").add({
      senderId: userId,
      demandeId,
      rawText: text,
      normalized: normalized,
      reason: isSuspect ? "coordinates" : "intent",
      timestamp: now,
    });
    return { status: "blocked" };
  }

  // D. ÉCRITURE (Uniquement si validé)
  await db.collection("demandes").doc(demandeId).collection("messages").add({
    senderId: userId,
    text: text,
    timestamp: now,
  });

  await db.collection("demandes").doc(demandeId).update({
    lastMessage: text,
    lastMessageTime: now,
    lastSenderId: userId
  });

  return { status: "ok" };
});