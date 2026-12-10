# BOZOR TJ — Firebase setup

Firebase project: `bozor-tj-113bd`

## 1. Turn on sign-in
Firebase Console → Build → Authentication → Get started → Sign-in method → Email/Password → Enable → Save.

## 2. Create Firestore
Firebase Console → Build → Firestore Database → Create database. Choose Production mode and a nearby available region. After creation, open the Rules tab, paste the full contents of `firestore.rules`, and Publish.

## 3. Create your owner account
Open Authentication → Users → Add user (or use the website's registration form after deployment). Create an account using your own email. Verify the email if Firebase asks.

## 4. Give only your account admin access
In Firestore Data, create collection `admins`. Create a document whose document ID is the exact UID of your owner account from Authentication → Users. Add a string field:
- field: `role`
- value: `owner`

Do not create an admin document for anyone else. Firestore rules deny client writes to this collection; manage it only from the Firebase Console.

## 5. Hosting
The Firebase Hosting site already exists. Deploying the repository requires Firebase CLI or a GitHub Actions deployment connection. Do not paste service-account private keys into chat or commit them to this repository.

## Security notes
- Firebase web config in `index.html` is public client configuration, not an admin credential.
- Firestore rules require sign-in to submit listings; new listings start as `pending`.
- Only a user with an `admins/{uid}` document can approve/delete listings.
- Admin membership must be assigned manually in Firebase Console by the project owner.
