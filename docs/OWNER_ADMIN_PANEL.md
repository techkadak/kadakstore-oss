# Owner Admin Panel (v3.5.0) — Setup Guide

Panel app ke andar hai: **Settings → OWNER ADMIN PANEL** (route `/owner-admin`).
Yeh entry aur screen sirf **verified owner Gmail** ko khulti hai. Abhi owner
Gmail placeholder hai — **`ridhirohit0@gmail.com`** — isliye panel abhi sab ke
liye band hai. Asli email invent/hardcode nahi kiya gaya.

## Owner ko kya karna hai (ek baar ka setup)

1. **Asli Gmail daalo** — do jagah, dono mein wahi email:
   - `app/lib/features/admin/owner_admin_config.dart` → `ownerGmail`
   - `firebase/firestore.rules` → `isAdminOwner()` mein `ridhirohit0@gmail.com`
2. **Firebase config confirm karo** — release build mein asal
   `google-services.json` hona chahiye aur Firebase Auth mein Google provider
   enable hona chahiye. Bina iske panel "Firebase available nahi hai" dikhayega.
3. **Firestore rules deploy karo** (repo se, deploy owner karega):
   `firebase deploy --only firestore:rules`
   Rules mein admin ko sirf **read** access hai (users/downloads/reviews),
   review delete (moderation), audit log create/read, notification queue
   create/read. Baaki owner-only protections waise ke waise hain.
4. **(Optional, recommended) Admin custom claim** — functions deploy karke
   owner login se `setAdminClaim` callable chalao; phir rules email ke saath
   `token.admin == true` bhi maante hain:
   `firebase deploy --only functions`
   Functions ke liye `OWNER_GMAIL` environment variable set karo.
5. **Broadcast notification** tabhi asal mein jayegi jab
   `sendAdminBroadcast` function deployed hoga. Tab tak panel notification
   ko `adminNotifications` mein **queue** karta hai (status `queued`) —
   jhootha "sent" nahi dikhta.

## Panel mein kya hai (sab asal Firestore data)

- **Overview** — registered users, naye users (7 din, sirf jab `createdAt`
  data ho), downloads (sirf logged-in, label saaf hai), reviews + avg rating,
  catalog apps, notification-token wale users, SHA-verified ratio, 7-din ke
  bar charts (custom painter). Jo query fail ho, woh card **Unavailable**
  dikhata hai — fake number kabhi nahi.
- **Users** — list + naam/username/email/UID search, streak/XP/level,
  timezone, notification-token hai/nahi (token khud kabhi nahi dikhta).
  Device model/installation data Firestore mein record hi nahi hota, panel
  mein yeh sach label ke saath likha hai.
- **Downloads** — app-wise table (downloads, unique users, SHA ✓) +
  recent downloads. Guest downloads record nahi hote.
- **Reviews** — saare reviews, delete (moderation) confirm + audit ke saath.
- **Control** — broadcast notification queue, CSV/JSON export (clipboard +
  share), audit log.

## Data sach (fake kuch nahi)

- Downloads sirf logged-in users ke hain (`users/{uid}/downloads`).
  Download event hook ab `source`/`platform` bhi record karta hai.
- Guest downloads, DAU, retention, device/installation — yeh data exist
  nahi karta, panel mein inka number nahi banta.
- Query limits: users 1000, downloads 2000, reviews 1000 — limit hit ho toh
  panel mein note dikhta hai ki ginti isse zyada ho sakti hai.

## Security

- UI chhupana kaafi nahi: asal enforcement Firestore rules
  (`isAdminOwner()`: `email_verified == true` + owner email ya admin claim)
  aur Cloud Functions mein hai.
- Non-owner ke liye route guard locked screen dikhata hai, data query chalti
  hi nahi.
- Har action (panel open, export, notification, review delete, claim set)
  `adminAuditLog` mein jata hai; audit log update/delete band hai.
  Notification queue aur review delete audit ke saath ek hi batch mein
  hote hain — bina audit entry ke woh action hoga hi nahi. Export pehle
  PII warning confirm + audit, phir share sheet; clipboard par chup-chaap
  copy nahi hota.
- `fcmToken` panel UI/logs/export mein kabhi nahi aata. (Firestore rules
  field-level filter nahi kar sakte, isliye owner client ko users doc
  poora milta hai — app token ko turant phenk kar sirf hai/nahi rakhti hai.)
- Admin read least-privilege hai: sirf `users` doc, downloads, reviews
  (delete), audit log aur notification queue. Favorites, collections,
  theme preferences, streak/achievements/rewards aur private
  publicProfiles admin ko bhi nahi milte.
- Admin claim sirf asal owner Gmail hi de/hata sakta hai (`setAdminClaim`,
  `admin:false` = revoke); admin-claim holder dusron ko admin nahi bana
  sakta. Broadcast function creator ko khud verify karta hai, duplicate
  event par dobara nahi bhejta, aur status sach bolta hai
  (`sent`/`partial`/`failed`/`no_recipients`/`rejected`).

## Deploy nahi kiya gaya

Is change mein rules/functions sirf repo mein likhe gaye hain. Deploy,
asli Gmail aur `google-services.json` — yeh teenon owner ke haath mein hain.
