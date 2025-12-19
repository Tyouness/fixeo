// On utilise les imports de la Version 2 (V2)
import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";

// 1. INITIALISATION
admin.initializeApp();

const db = admin.firestore();

// --- FONCTION 1 : SUPPRESSION DE COMPTE (V2) ---
export const deleteMyAccount = onCall(async (request) => {
  // En V2, tout est dans "request"
  const auth = request.auth;

  // Vérification Auth
  if (!auth) {
    throw new HttpsError("unauthenticated", "Non connecté.");
  }

  const uid = auth.uid;
  const jobRef = db.collection("deletion_jobs").doc(uid);
  const userRef = db.collection("users").doc(uid);

  try {
    // A. Démarrage
    await jobRef.set({
      uid: uid,
      status: "started",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // B. Soft Delete
    await userRef.update({
      account_status: "deleted",
      deletedAt: admin.firestore.FieldValue.serverTimestamp(),
      displayName: "Utilisateur Supprimé",
      email: `deleted_${uid}@fixeo.anon`,
      phone: `deleted_${uid}`,
      defaultAddress: null,
      preferences: null
    });

    await jobRef.update({ status: "firestore_done" });

    // C. Hard Delete
    await admin.auth().deleteUser(uid);
    await jobRef.update({ status: "auth_done" });

    // D. Fin
    await jobRef.update({ 
        status: "done",
        completedAt: admin.firestore.FieldValue.serverTimestamp()
    });

    return { success: true };

  } catch (error: any) {
    console.error(`Erreur suppression ${uid}:`, error);
    await jobRef.set({ 
        status: "failed", 
        error: error.message || "Unknown error",
        failedAt: admin.firestore.FieldValue.serverTimestamp()
    }, { merge: true });
    
    throw new HttpsError("internal", "Erreur lors de la suppression.");
  }
});

// --- FONCTION 2 : CRÉATION TICKET (V2) ---
export const createTicket = onCall(async (request) => {
  const auth = request.auth;
  // En V2, les données envoyées par l'appli sont dans request.data
  const { subject, message, appVersion } = request.data;

  if (!auth) {
    throw new HttpsError("unauthenticated", "Login requis.");
  }

  if (!subject || subject.length > 120) {
    throw new HttpsError("invalid-argument", "Sujet trop long (max 120).");
  }
  if (!message || message.length > 2000) {
    throw new HttpsError("invalid-argument", "Message trop long (max 2000).");
  }

  await db.collection("tickets").add({
    userId: auth.uid,
    userEmail: auth.token.email || "unknown",
    subject: subject,
    message: message,
    status: "open",
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    appVersion: appVersion || "1.0",
  });

  return { success: true };
});