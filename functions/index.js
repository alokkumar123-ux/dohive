const {initializeApp} = require("firebase-admin/app");
const {FieldPath, FieldValue, getFirestore} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");
const {logger} = require("firebase-functions");
const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {HttpsError, onCall} = require("firebase-functions/v2/https");
const {
  canDeliverAlert,
  createGovtListing,
  isAuthorizedAdmin,
  isGovtListingOpen,
} = require("./govt-alerts");

initializeApp();
const db = getFirestore();
const preferences = db.collection("govtAlertPreferences");
const devices = db.collection("govtAlertDevices");
const notices = db.collection("govtJobNotices");
const deliveryWindowMs = 5 * 60 * 1000;

function requireSignIn(request) {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in first.");
  return request.auth.uid;
}

async function requireAdmin(request) {
  const uid = requireSignIn(request);
  if (!await isAuthorizedAdmin(db, request.auth.token.phone_number)) {
    throw new HttpsError("permission-denied", "Only authorized admins can manage listings.");
  }
  return uid;
}

exports.setGovtExamUpdates = onCall(async (request) => {
  const uid = requireSignIn(request);
  const enabled = request.data?.enabled;
  if (typeof enabled !== "boolean") {
    throw new HttpsError("invalid-argument", "Choose whether to receive government exam updates.");
  }
  const ref = preferences.doc(uid);
  await db.runTransaction(async (transaction) => {
    const current = (await transaction.get(ref)).data();
    if ((current?.enabled === true) === enabled) return;
    transaction.set(ref, {
      enabled,
      enabledSince: enabled ? FieldValue.serverTimestamp() : null,
    });
  });
  return {enabled};
});

exports.syncGovtAlertDevice = onCall(async (request) => {
  const uid = requireSignIn(request);
  const {fid, active} = request.data ?? {};
  if (typeof fid !== "string" || !/^[A-Za-z0-9_-]{20,32}$/.test(fid) ||
      typeof active !== "boolean") {
    throw new HttpsError("invalid-argument", "Invalid notification device.");
  }

  const ref = devices.doc(fid);
  return db.runTransaction(async (transaction) => {
    const current = (await transaction.get(ref)).data();
    if (!active) {
      if (current?.uid === uid) transaction.delete(ref);
      return {active: false};
    }
    const preference = (await transaction.get(preferences.doc(uid))).data();
    if (preference?.enabled !== true) {
      if (current?.uid === uid) transaction.delete(ref);
      return {active: false};
    }
    transaction.set(ref, {uid});
    return {active: true};
  });
});

exports.publishGovtJob = onCall(async (request) => {
  const uid = await requireAdmin(request);
  const listing = createGovtListing(request.data);
  if (!listing || !isGovtListingOpen(listing)) {
    throw new HttpsError("invalid-argument", "Enter valid opening details, an HTTPS link, and a deadline that has not passed.");
  }

  const jobRef = db.collection("jobs").doc(listing.id);
  const noticeRef = notices.doc(listing.id);
  await db.runTransaction(async (transaction) => {
    const [existingJob, existingNotice] = await transaction.getAll(jobRef, noticeRef);
    if (existingNotice.data()?.publishedBy === uid) return;
    if (existingJob.exists || existingNotice.exists) {
      throw new HttpsError("already-exists", "This job has already been published.");
    }
    transaction.create(jobRef, listing);
    transaction.create(noticeRef, {
      jobId: listing.id,
      title: listing.title,
      department: listing.company,
      publishedAt: FieldValue.serverTimestamp(),
      publishedBy: uid,
    });
  });
});

exports.manageListing = onCall(async (request) => {
  await requireAdmin(request);
  const {id, operation, visibility, job} = request.data ?? {};
  if (typeof id !== "string" || id.length > 512 || !id || id.includes("/") || id === "." || id === "..") {
    throw new HttpsError("invalid-argument", "Choose a valid listing.");
  }
  const jobRef = db.collection("jobs").doc(id);
  if (operation === "visibility" && ["active", "closed", "hidden"].includes(visibility)) {
    await db.runTransaction(async (transaction) => {
      const current = (await transaction.get(jobRef)).data();
      if (!current) throw new HttpsError("not-found", "This listing is unavailable.");
      if (visibility === "active" && current.isGovt &&
          !isGovtListingOpen({...current, visibility})) {
        throw new HttpsError("failed-precondition", "Update the application deadline before reopening.");
      }
      transaction.update(jobRef, {visibility});
    });
    return;
  }
  const edited = operation === "edit" ? createGovtListing({...job, id}) : null;
  if (!edited) throw new HttpsError("invalid-argument", "Enter valid government opening details.");
  await db.runTransaction(async (transaction) => {
    const noticeRef = notices.doc(id);
    const [current, notice] = await transaction.getAll(jobRef, noticeRef);
    if (current.data()?.isGovt !== true || current.data()?.isAdminPosted !== true) {
      throw new HttpsError("not-found", "This government opening is unavailable.");
    }
    transaction.update(jobRef, {
      title: edited.title,
      company: edited.company,
      location: edited.location,
      salary: edited.salary,
      salaryPeriod: edited.salaryPeriod,
      applyUrl: edited.applyUrl,
      qualification: edited.qualification,
      openings: edited.openings,
      overview: edited.overview,
      deadline: edited.deadline,
      deadlineDate: edited.deadlineDate,
    });
    if (notice.exists) transaction.update(noticeRef, {title: edited.title, department: edited.company});
  });
});

async function deliverNotice(snapshot, installationId, expiresAt) {
  const deviceRef = devices.doc(installationId);
  const claimRef = snapshot.ref.collection("deliveries").doc(installationId);
  const notice = snapshot.data();
  const target = await db.runTransaction(async (transaction) => {
    const [device, claim, listing] = await transaction.getAll(deviceRef, claimRef, db.collection("jobs").doc(notice.jobId));
    if (!device.exists || claim.exists || !isGovtListingOpen(listing.data())) return null;
    const {uid} = device.data();
    const preference = (await transaction.get(preferences.doc(uid))).data();
    if (!canDeliverAlert(preference, notice.publishedAt) || Date.now() >= expiresAt) {
      return null;
    }
    transaction.create(claimRef, {attemptedAt: FieldValue.serverTimestamp()});
    return {uid, title: listing.data().title};
  });
  if (!target || Date.now() >= expiresAt) return;
  if (process.env.FUNCTIONS_EMULATOR === "true") return;

  try {
    await getMessaging().send({
      fid: installationId,
      notification: {title: "New government job", body: target.title},
      data: {kind: "govt_job", jobId: notice.jobId, recipientUid: target.uid},
      android: {ttl: Math.max(0, expiresAt - Date.now()), notification: {tag: notice.jobId}},
      apns: {headers: {"apns-expiration": String(Math.floor(expiresAt / 1000))}},
    });
  } catch (error) {
    const invalidRegistration = error.code === "messaging/installation-id-not-registered";
    if (!invalidRegistration) {
      logger.warn("Could not send government job push", {jobId: notice.jobId, code: error.code});
      return;
    }
    await db.runTransaction(async (transaction) => {
      const current = (await transaction.get(deviceRef)).data();
      if (current?.uid === target.uid) {
        transaction.delete(deviceRef);
      }
    });
  }
}

exports.sendGovtJobAlerts = onDocumentCreated({
  document: "govtJobNotices/{jobId}",
  retry: true,
  timeoutSeconds: 300,
}, async (event) => {
  const snapshot = event.data;
  if (!snapshot) return;
  const expiresAt = snapshot.data().publishedAt.toMillis() + deliveryWindowMs;
  if (!isGovtListingOpen((await db.collection("jobs").doc(snapshot.id).get()).data())) return;
  const ordered = devices.orderBy(FieldPath.documentId()).limit(50);
  let after;
  while (Date.now() < expiresAt) {
    const page = await (after ? ordered.startAfter(after) : ordered).get();
    if (page.empty) return;
    await Promise.all(page.docs.map((device) => deliverNotice(snapshot, device.id, expiresAt)));
    if (page.size < 50) return;
    after = page.docs.at(-1);
  }
});
