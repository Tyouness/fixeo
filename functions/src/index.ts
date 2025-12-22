import { onCall, HttpsError } from "firebase-functions/v2/https";
import { onDocumentCreated, onDocumentUpdated } from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";

admin.initializeApp();

// ✅ Initialisation "lazy" (plus légère au démarrage)
const getDb = () => admin.firestore();

/**
 * MOTEUR DE NORMALISATION PHONÉTIQUE ET SYMBOLIQUE
 */
function absoluteNormalize(text: string): string {
  let output = text.toLowerCase()
    .normalize("NFD").replace(/[\u0300-\u036f]/g, ""); 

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

  const noiseWords = ['le', 'la', 'les', 'de', 'du', 'des', 'un', 'une', 'sur', 'pour', 'dans', 'avec'];
  
  return output
    .replace(/['’]/g, ' ') 
    .replace(/[^a-z0-9\s]/g, '') 
    .split(/\s+/) 
    .filter(word => word.length > 1 && !noiseWords.includes(word)) 
    .join(''); 
}

/**
 * MESSAGERIE SÉCURISÉE (Filtrage anti-fraude)
 */
export const sendMessage = onCall({ maxInstances: 10 }, async (request) => {
  const auth = request.auth;
  if (!auth) throw new HttpsError("unauthenticated", "Connexion requise.");

  const { demandeId, text } = request.data;
  const userId = auth.uid;
  const now = admin.firestore.Timestamp.now();
  const db = getDb();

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

  const intentPatterns = [
    /n[uu]m.*[ée]r?o?/i, /t[ée]l.*ph?o?n?e?/i, /wh?ats?.*app/i, /c[ao]ntact/i,
    /p[ay].*p[ao]l/i, /vir.*m[ée]nt/i, /li[quu].*id/i, /esp[èe]c/i, /bl[aa]ck/i, /cash/i,
    /h[o0]rs.*app/i, /h[o0]rs.*plat/i, /annul.*app/i, /app?ell?.*moi/i, /r[ée]v[o0]l/i, 
    /lydi[aa]/i, /inst[aa]/i, /s[ee]nap/i, /t[ee]l[ee]g/i, /f[aa]ceb/i, /m[aa]il/i, /adr[ee]ss/i
  ];

  const hasForbiddenIntent = intentPatterns.some(pattern => pattern.test(rawSpaceless) || pattern.test(currentNormalized));

  const isSuspect = 
    /\d{8,}/.test(normalized) || 
    /at.*com|at.*fr|arobase/.test(currentNormalized) || 
    /http|www|bitly/.test(currentNormalized) || 
    /(0|zero|o)[67]/.test(normalized); 

  if (isSuspect || hasForbiddenIntent) {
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

/**
 * NOTIFICATIONS : NOUVELLE DEMANDE PUBLIÉE
 */
export const onDemandeCreated = onDocumentCreated("demandes/{demandeId}", async (event) => {
  const demande = event.data?.data();
  if (!demande) return;

  const db = getDb();
  const category = demande.category;
  const titre = demande.title;
  const clientPseudo = demande.client_pseudo || "Un client";

  const artisansSnapshot = await db.collection("users")
    .where("role", "in", ["artisan", "pro"])
    .where("artisan_profile.categories", "array-contains", category)
    .get();

  const tasks: Promise<any>[] = [];

  artisansSnapshot.forEach((doc) => {
    const artisan = doc.data();
    if (artisan.fcmToken) {
      tasks.push(admin.messaging().send({
        notification: {
          title: `Nouveau chantier : ${category} !`,
          body: `${clientPseudo} a besoin de : ${titre}`,
        },
        token: artisan.fcmToken,
      }));
    }

    if (artisan.email) {
      tasks.push(db.collection("mail").add({
        to: artisan.email,
        message: {
          subject: `Fixeo : Nouvelle opportunité en ${category}`,
          html: `<h3>Bonjour !</h3><p>Un nouveau chantier "<strong>${titre}</strong>" est disponible.</p>`,
        }
      }));
    }
  });

  return Promise.all(tasks);
});

/**
 * NOTIFICATIONS : ARTISAN ACCEPTE LE CHANTIER
 */
export const onDemandeAccepted = onDocumentUpdated("demandes/{demandeId}", async (event) => {
  const newData = event.data?.after.data();
  const oldData = event.data?.before.data();

  if (!newData || !oldData) return;

  if (oldData.status !== "proposed" && newData.status === "proposed") {
    const db = getDb();
    const clientEmail = newData.client_email;
    const artisanName = newData.proposed_artisan_pseudo || "Un artisan";

    const clientDoc = await db.collection("users").doc(newData.client_id).get();
    const clientToken = clientDoc.data()?.fcmToken;

    const clientTasks: Promise<any>[] = [];

    if (clientToken) {
      clientTasks.push(admin.messaging().send({
        notification: {
          title: "Artisan disponible !",
          body: `${artisanName} a répondu à votre demande.`,
        },
        token: clientToken,
      }));
    }

    if (clientEmail) {
      clientTasks.push(db.collection("mail").add({
        to: clientEmail,
        message: {
          subject: "Un artisan souhaite intervenir !",
          text: `${artisanName} vient de répondre à votre demande sur Fixeo.`,
        }
      }));
    }
    return Promise.all(clientTasks);
  }
  return;
});

/**
 * 🔔 NOUVEAU : NOTIFICATIONS PUSH POUR LES MESSAGES DU CHAT
 */
export const onMessageCreated = onDocumentCreated("demandes/{demandeId}/messages/{messageId}", async (event) => {
  const messageData = event.data?.data();
  if (!messageData) return;

  const db = getDb();
  const senderId = messageData.senderId;
  const text = messageData.text;
  const demandeId = event.params.demandeId;

  // 1. Récupérer la demande pour identifier les participants
  const demandeDoc = await db.collection("demandes").doc(demandeId).get();
  const demande = demandeDoc.data();
  if (!demande) return;

  // 2. Déterminer qui doit recevoir la notification
  // Si l'envoyeur est le client, le destinataire est l'artisan (et inversement)
  const recipientId = (senderId === demande.client_id) ? demande.proposed_artisan_id : demande.client_id;
  
  if (!recipientId) return;

  // 3. Récupérer le token du destinataire
  const recipientDoc = await db.collection("users").doc(recipientId).get();
  const token = recipientDoc.data()?.fcmToken;

  if (token) {
    return admin.messaging().send({
      notification: {
        title: "Nouveau message sur Fixeo",
        body: text.length > 60 ? text.substring(0, 57) + "..." : text,
      },
      data: {
        demandeId: demandeId,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
        type: "chat"
      },
      token: token,
    });
  }
  return;
});