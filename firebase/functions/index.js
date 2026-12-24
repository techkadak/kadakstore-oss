'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { getAuth } = require('firebase-admin/auth');

initializeApp();
const db = getFirestore();

const ACTIVITY_XP = Object.freeze({
  lesson: 40,
  tip: 25,
  appGuide: 30,
  quiz: 50,
  aiChallenge: 45,
  tutorial: 45,
  knowledgeTask: 35,
});

const MILESTONES = [
  { days: 1, title: 'Beginner', badge: 'first_step', rarity: 'common' },
  { days: 3, title: 'Curious Mind', badge: 'three_day_starter', rarity: 'common' },
  { days: 7, title: 'Tech Explorer', badge: 'seven_day_warrior', rarity: 'rare' },
  { days: 14, title: 'Digital Learner', badge: 'two_week_champion', rarity: 'rare' },
  { days: 21, title: 'Knowledge Seeker', badge: 'perfect_week', rarity: 'epic' },
  { days: 30, title: 'Tech Warrior', badge: 'monthly_master', rarity: 'epic' },
  { days: 50, title: 'Tech Master', badge: 'learning_champion', rarity: 'epic' },
  { days: 75, title: 'Innovation Expert', badge: 'android_expert', rarity: 'legendary' },
  { days: 100, title: 'Tech Legend', badge: 'hundred_day_legend', rarity: 'legendary' },
  { days: 180, title: 'Elite Innovator', badge: 'perfect_month', rarity: 'mega' },
  { days: 365, title: 'Ultimate Tech Legend', badge: 'ultimate_tech_legend', rarity: 'mega' },
];

function formatDateInTimezone(date, timezone) {
  try {
    return new Intl.DateTimeFormat('en-CA', {
      timeZone: timezone || 'Asia/Kolkata',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    }).format(date);
  } catch (_) {
    return new Intl.DateTimeFormat('en-CA', {
      timeZone: 'UTC',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    }).format(date);
  }
}

function daysBetweenCivilDates(prevYmd, nextYmd) {
  if (!prevYmd || !/^\d{4}-\d{2}-\d{2}$/.test(prevYmd)) return 9999;
  const [y1, m1, d1] = prevYmd.split('-').map(Number);
  const [y2, m2, d2] = nextYmd.split('-').map(Number);
  const utc1 = Date.UTC(y1, m1 - 1, d1);
  const utc2 = Date.UTC(y2, m2 - 1, d2);
  return Math.round((utc2 - utc1) / 86400000);
}

function computeLevelFromXp(xp) {
  let lvl = 1;
  while (lvl < 100) {
    const neededNext = Math.floor(45 * lvl * (lvl + 1) * 0.5);
    if (xp < neededNext) break;
    lvl++;
  }
  return lvl;
}

function highestTitleForStreak(streak, existingTitles) {
  const unlocked = new Set(Array.isArray(existingTitles) ? existingTitles : []);
  for (const m of MILESTONES) {
    if (streak >= m.days) unlocked.add(m.title);
  }
  let topTitle = 'Beginner';
  for (const m of MILESTONES) {
    if (unlocked.has(m.title)) topTitle = m.title;
  }
  return { topTitle, unlockedList: Array.from(unlocked) };
}

exports.completeLearningActivity = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Sign in required to validate streaks on server.');
  }
  const uid = request.auth.uid;
  const data = request.data || {};
  const activityType = String(data.activityType || '');
  const activityId = String(data.activityId || '').trim();
  const clientDate = data.activityDate ? String(data.activityDate) : null;
  const useFreezeIfMissedOneDay = Boolean(data.useFreeze);

  if (!ACTIVITY_XP[activityType]) {
    throw new HttpsError('invalid-argument', 'Invalid qualifying learning activityType.');
  }
  if (!activityId || activityId.length > 96) {
    throw new HttpsError('invalid-argument', 'Valid activityId required.');
  }

  const userRef = db.collection('users').doc(uid);

  const result = await db.runTransaction(async (tx) => {
    const userSnap = await tx.get(userRef);
    const u = userSnap.exists ? userSnap.data() : {};
    const tz = u.timezone || data.timezone || 'Asia/Kolkata';

    // Server determines today's calendar date in user's configured timezone.
    const serverToday = formatDateInTimezone(new Date(), tz);
    // Allow offline sync up to 2 days back only if it falls on or before serverToday
    let targetDate = serverToday;
    if (clientDate && /^\d{4}-\d{2}-\d{2}$/.test(clientDate)) {
      const lag = daysBetweenCivilDates(clientDate, serverToday);
      if (lag >= 0 && lag <= 2) {
        targetDate = clientDate;
      }
    }

    const dayRef = userRef.collection('streakHistory').doc(targetDate);
    const completedLessonRef = userRef.collection('completedActivities').doc(activityId);
    const [daySnap, lessonSnap] = await Promise.all([tx.get(dayRef), tx.get(completedLessonRef)]);

    const alreadyQualifiedToday = daySnap.exists && daySnap.data().completed === true;
    const alreadyCompletedLesson = lessonSnap.exists;

    let awardedXp = 0;
    const baseXp = ACTIVITY_XP[activityType];
    if (!alreadyCompletedLesson) {
      const boostUntil = Number(u.xpBoostUntilMs || 0);
      const mult = boostUntil > Date.now() ? 2 : 1;
      awardedXp = baseXp * mult;
    }

    let currentStreak = Number(u.currentStreak || 0);
    let longestStreak = Number(u.longestStreak || 0);
    let totalLearningDays = Number(u.totalLearningDays || 0);
    let totalXP = Number(u.totalXP || 0) + awardedXp;
    let streakFreezes = Number(u.streakFreezes || 0);
    let freezeUsed = false;
    const prevDate = u.lastQualifiedActivityDate || '';

    if (!alreadyQualifiedToday) {
      const gap = daysBetweenCivilDates(prevDate, targetDate);
      if (!prevDate || gap <= 0) {
        currentStreak = Math.max(currentStreak, 1);
      } else if (gap === 1) {
        currentStreak += 1;
      } else if (gap === 2 && useFreezeIfMissedOneDay && streakFreezes > 0) {
        streakFreezes -= 1;
        freezeUsed = true;
        currentStreak += 1;
      } else {
        currentStreak = 1;
      }
      totalLearningDays += 1;
      longestStreak = Math.max(longestStreak, currentStreak);
    }

    const { topTitle, unlockedList } = highestTitleForStreak(currentStreak, u.unlockedTitles);
    const currentLevel = computeLevelFromXp(totalXP);

    const nextLastDate = !prevDate || daysBetweenCivilDates(prevDate, targetDate) >= 0 ? targetDate : prevDate;

    tx.set(
      userRef,
      {
        currentStreak,
        longestStreak,
        totalLearningDays,
        totalXP,
        currentLevel,
        currentTitle: topTitle,
        unlockedTitles: unlockedList,
        lastQualifiedActivityDate: nextLastDate,
        timezone: tz,
        streakFreezes,
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    if (!alreadyQualifiedToday) {
      tx.set(dayRef, {
        completed: true,
        activityType,
        activityId,
        completedAt: FieldValue.serverTimestamp(),
        earnedXP: awardedXp,
      });
    }

    if (!alreadyCompletedLesson) {
      tx.set(completedLessonRef, {
        activityId,
        activityType,
        completedAt: FieldValue.serverTimestamp(),
        earnedXP: awardedXp,
      });
    }

    const milestoneHit = MILESTONES.find((m) => m.days === currentStreak && !alreadyQualifiedToday);
    if (milestoneHit) {
      const rewardId = `milestone_${milestoneHit.days}`;
      const rewardRef = userRef.collection('rewards').doc(rewardId);
      tx.set(
        rewardRef,
        {
          rewardType: 'treasure_chest',
          chestRarity: milestoneHit.rarity,
          milestoneDays: milestoneHit.days,
          claimed: false,
          createdAt: FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
      const achRef = userRef.collection('achievements').doc(milestoneHit.badge);
      tx.set(
        achRef,
        {
          unlocked: true,
          unlockedAt: FieldValue.serverTimestamp(),
          progress: currentStreak,
        },
        { merge: true }
      );
    }

    if (u.streakPublicVisible !== false) {
      const pubRef = db.collection('publicProfiles').doc(uid);
      tx.set(
        pubRef,
        {
          uid,
          displayName: u.displayName || 'Kadak Learner',
          username: u.username || 'kadak_learner',
          currentStreak,
          longestStreak,
          totalLearningDays,
          currentTitle: topTitle,
          selectedBadge: u.selectedBadge || (milestoneHit ? milestoneHit.badge : 'first_step'),
          currentLevel,
          streakPublicVisible: true,
          updatedAt: FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
    }

    return {
      ok: true,
      streakIncremented: !alreadyQualifiedToday,
      currentStreak,
      longestStreak,
      totalXP,
      awardedXp,
      currentLevel,
      currentTitle: topTitle,
      freezeUsed,
      milestoneRewardId: milestoneHit ? `milestone_${milestoneHit.days}` : null,
      date: targetDate,
    };
  });

  return result;
});

exports.claimTreasureChest = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Sign in required.');
  }
  const uid = request.auth.uid;
  const rewardId = String((request.data && request.data.rewardId) || '').trim();
  if (!rewardId) {
    throw new HttpsError('invalid-argument', 'rewardId required.');
  }

  const userRef = db.collection('users').doc(uid);
  const rewardRef = userRef.collection('rewards').doc(rewardId);

  return db.runTransaction(async (tx) => {
    const [userSnap, rewardSnap] = await Promise.all([tx.get(userRef), tx.get(rewardRef)]);
    if (!rewardSnap.exists) {
      throw new HttpsError('not-found', 'Reward chest does not exist.');
    }
    const reward = rewardSnap.data();
    if (reward.claimed === true) {
      throw new HttpsError('already-exists', 'Reward chest already claimed.');
    }

    const rarity = reward.chestRarity || 'common';
    const bonusXp =
      rarity === 'mega' ? 150 : rarity === 'legendary' ? 100 : rarity === 'epic' ? 75 : rarity === 'rare' ? 50 : 25;
    const freezeGrant = rarity === 'mega' || rarity === 'legendary' ? 1 : 0;

    const u = userSnap.exists ? userSnap.data() : {};
    const totalXP = Number(u.totalXP || 0) + bonusXp;
    const currentLevel = computeLevelFromXp(totalXP);
    const streakFreezes = Math.min(30, Number(u.streakFreezes || 0) + freezeGrant);
    const boostUntilMs = rarity === 'mega' || rarity === 'epic' ? Date.now() + 20 * 60 * 1000 : Number(u.xpBoostUntilMs || 0);

    tx.update(rewardRef, {
      claimed: true,
      claimedAt: FieldValue.serverTimestamp(),
      awardedXp: bonusXp,
      awardedFreezes: freezeGrant,
    });
    tx.set(
      userRef,
      {
        totalXP,
        currentLevel,
        streakFreezes,
        xpBoostUntilMs: boostUntilMs,
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    return { ok: true, rewardId, bonusXp, freezeGrant, totalXP, currentLevel, xpBoostUntilMs: boostUntilMs };
  });
});

exports.sendStreakAtRiskReminders = onSchedule('every 60 minutes', async () => {
  const snap = await db.collection('users').where('streakAtRiskReminders', '==', true).limit(300).get();
  const messaging = getMessaging();
  const messages = [];

  for (const doc of snap.docs) {
    const u = doc.data();
    const token = u.fcmToken;
    if (!token || !u.currentStreak || Number(u.currentStreak) <= 0) continue;
    const tz = u.timezone || 'Asia/Kolkata';
    const todayYmd = formatDateInTimezone(new Date(), tz);
    if (u.lastQualifiedActivityDate === todayYmd) continue;

    let hourInTz = 20;
    try {
      const parts = new Intl.DateTimeFormat('en-US', {
        timeZone: tz,
        hour: '2-digit',
        hour12: false,
      }).format(new Date());
      hourInTz = Number(parts);
    } catch (_) {}

    if (hourInTz === 20) {
      messages.push({
        token,
        notification: {
          title: `Keep your ${u.currentStreak}-day Tech Kadak streak alive!`,
          body: 'Take 1 quick lesson or daily quiz before midnight to protect your streak.',
        },
        data: { route: '/streak/learn', type: 'streak_at_risk' },
      });
    }
  }

  if (messages.length > 0) {
    await messaging.sendEach(messages);
  }
});


// =====================================================================
// Owner Admin Panel (v3.5.0) — SKELETON, deploy owner karega.
// Owner pehchan: OWNER_GMAIL env/config (placeholder 'ridhirohit0@gmail.com'
// ke saath koi match nahi karega) ya pehle se set admin custom claim.
// =====================================================================
const OWNER_GMAIL = (process.env.OWNER_GMAIL || 'ridhirohit0@gmail.com')
  .trim()
  .toLowerCase();
const OWNER_GMAIL_IS_PLACEHOLDER =
  OWNER_GMAIL.startsWith('[') || !OWNER_GMAIL.includes('@');

function isOwnerEmail(email, emailVerified) {
  return (
    !OWNER_GMAIL_IS_PLACEHOLDER &&
    emailVerified === true &&
    typeof email === 'string' &&
    email.trim().toLowerCase() === OWNER_GMAIL
  );
}

// Admin claim dena/lena owner-email ke barabar power hai (saare users ka
// PII read, broadcast, review delete) — isliye sirf asal owner Gmail hi
// claim badal sakta hai, koi bhi admin-claim holder nahi. Warna ek
// compromised admin chupke se dusron ko admin bana kar hamesha ke liye
// ghus sakta tha, aur revoke ka koi raasta hi nahi tha.
// data: {uid, admin?: boolean} — admin:false matlab claim hatao.
exports.setAdminClaim = onCall(async (request) => {
  const token = request.auth && request.auth.token;
  if (!token || !isOwnerEmail(token.email, token.email_verified)) {
    throw new HttpsError('permission-denied', 'Sirf owner ke liye hai.');
  }
  const targetUid = request.data && request.data.uid;
  if (
    !targetUid ||
    typeof targetUid !== 'string' ||
    targetUid.length > 128
  ) {
    throw new HttpsError('invalid-argument', 'uid chahiye.');
  }
  const grant = !(request.data && request.data.admin === false);
  let target;
  try {
    target = await getAuth().getUser(targetUid);
  } catch (_) {
    throw new HttpsError('not-found', 'Yeh uid exist nahi karta.');
  }
  // Baaki custom claims mitao mat — sirf admin flag badlo.
  const claims = { ...(target.customClaims || {}) };
  if (grant) {
    claims.admin = true;
  } else {
    delete claims.admin;
  }
  await getAuth().setCustomUserClaims(targetUid, claims);
  await db.collection('adminAuditLog').add({
    action: grant ? 'admin_claim_set' : 'admin_claim_revoked',
    detail: targetUid,
    actorUid: request.auth.uid,
    createdAt: FieldValue.serverTimestamp(),
  });
  return { ok: true, uid: targetUid, admin: grant };
});

// adminNotifications mein queued broadcast -> sab users ke fcmToken par FCM.
// Token panel mein kabhi nahi aata; yeh function server par hi padhta hai.
// Rules owner-create enforce karte hain, lekin function khud bhi creator
// verify karta hai — rules deploy peeche reh jaye ya galti se khul jaye
// toh bhi koi bhi doc bana kar sab ko notification nahi bhej sakta.
exports.sendAdminBroadcast = onDocumentCreated(
  'adminNotifications/{notifId}',
  async (event) => {
    const snap = event.data;
    if (!snap) return;
    const notif = snap.data();
    if (!notif || notif.status !== 'queued') return;

    const reject = async (reason) => {
      await snap.ref.update({
        status: 'rejected',
        rejectedAt: FieldValue.serverTimestamp(),
        rejectReason: reason,
      });
      await db.collection('adminAuditLog').add({
        action: 'notification_rejected',
        detail: reason,
        actorUid: typeof notif.createdBy === 'string' ? notif.createdBy : 'unknown',
        createdAt: FieldValue.serverTimestamp(),
      });
    };

    if (
      typeof notif.title !== 'string' ||
      notif.title.trim().length === 0 ||
      notif.title.length > 120 ||
      typeof notif.body !== 'string' ||
      notif.body.trim().length === 0 ||
      notif.body.length > 1000
    ) {
      await reject('invalid_title_or_body');
      return;
    }
    let creator = null;
    try {
      if (typeof notif.createdBy === 'string' && notif.createdBy) {
        creator = await getAuth().getUser(notif.createdBy);
      }
    } catch (_) {
      creator = null;
    }
    const creatorIsOwner =
      creator &&
      creator.emailVerified === true &&
      ((creator.customClaims && creator.customClaims.admin === true) ||
        isOwnerEmail(creator.email, creator.emailVerified));
    if (!creatorIsOwner) {
      await reject('creator_not_owner');
      return;
    }

    // Idempotency: pehle transaction mein queued -> sending claim karo.
    // Event redelivery / retry par dusri baar broadcast nahi jayega.
    // Beech mein crash ho toh status 'sending' par atka rahega (sach
    // dikhega) — duplicate bhejne se behtar hai.
    const claimed = await db.runTransaction(async (tx) => {
      const fresh = await tx.get(snap.ref);
      if (!fresh.exists || fresh.data().status !== 'queued') return false;
      tx.update(snap.ref, {
        status: 'sending',
        claimedAt: FieldValue.serverTimestamp(),
      });
      return true;
    });
    if (!claimed) return;

    // Saare users paginate karo (1000 par chup-chaap rukna galat ginti
    // deta tha), token dedupe karo taaki ek device ko do baar na jaye.
    const byToken = new Map(); // token -> user doc ref (invalid saaf karne ko)
    let lastDoc = null;
    for (;;) {
      let q = db.collection('users').orderBy('__name__').limit(1000);
      if (lastDoc) q = q.startAfter(lastDoc);
      const page = await q.get();
      if (page.empty) break;
      for (const doc of page.docs) {
        const t = doc.data().fcmToken;
        if (typeof t === 'string' && t.length > 0 && !byToken.has(t)) {
          byToken.set(t, doc.ref);
        }
      }
      lastDoc = page.docs[page.docs.length - 1];
      if (page.size < 1000) break;
    }
    const tokens = [...byToken.keys()];

    // FCM multicast ek baar mein max 500 token leta hai — 500 se zyada
    // par poora broadcast throw ho jata tha. Chunk karke bhejo.
    let successCount = 0;
    let failureCount = 0;
    const invalidRefs = [];
    for (let i = 0; i < tokens.length; i += 500) {
      const chunk = tokens.slice(i, i + 500);
      const res = await getMessaging().sendEachForMulticast({
        tokens: chunk,
        notification: { title: notif.title, body: notif.body },
        data: { type: 'admin_broadcast' },
      });
      successCount += res.successCount;
      failureCount += res.failureCount;
      res.responses.forEach((r, j) => {
        const code = r.error && r.error.code;
        if (
          code === 'messaging/registration-token-not-registered' ||
          code === 'messaging/invalid-registration-token'
        ) {
          invalidRefs.push(byToken.get(chunk[j]));
        }
      });
    }
    // Mare hue token users doc se hatao — panel ka "token wale users"
    // number sach rahe aur agli baar fail na ho.
    await Promise.allSettled(
      invalidRefs.map((ref) =>
        ref.update({ fcmToken: FieldValue.delete() }),
      ),
    );

    // Status sach bolo: koi recipient nahi / sab fail / kuch fail —
    // teeno ko 'sent' kehna jhooth tha.
    const status =
      tokens.length === 0
        ? 'no_recipients'
        : successCount === 0
          ? 'failed'
          : failureCount > 0
            ? 'partial'
            : 'sent';
    await snap.ref.update({
      status,
      sentAt: FieldValue.serverTimestamp(),
      recipientCount: tokens.length,
      successCount,
      failureCount,
    });
    await db.collection('adminAuditLog').add({
      action: 'notification_sent',
      detail: `${notif.title} -> ${successCount}/${tokens.length} (${status})`,
      actorUid: notif.createdBy || 'system',
      createdAt: FieldValue.serverTimestamp(),
    });
  },
);
