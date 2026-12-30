# Dohive • Jobs. Gigs. A Brighter You.

Dohive is a Flutter application engineered to provide a **100% Apple iOS UI/UX experience** for finding, applying, and posting jobs and gigs. It connects individuals who have tasks/work with individuals who need money.

---

## 📱 Features & Exact Screen Implementations

### 1. Home Screen (Exact Image Match)
- **Status Bar & iOS Header**: Clean iOS status bar with "9:41", Dynamic Island, and cellular/wifi indicators.
- **Branded Header**: Distinctive **Dohive** logo in deep pine teal (`#0C5A52`), subtext *"Jobs. Gigs. A Brighter You."*, and notification bell with an unread indicator.
- **Search & Filter**: iOS rounded search input with instant search filtering and a filter sheet slider.
- **Hero Banner**: Mint/teal gradient card featuring *"More Opportunities A Brighter Tomorrow"* with friendly character illustration and *"Let's Go →"* button.
- **5 Category Tiles**:
  - 🏛️ **Govt Jobs**
  - 💼 **Private Jobs**
  - 📍 **Local Jobs**
  - 💻 **Freelance**
  - 🕒 **Part Time**
- **Recommended for you**:
  - **Data Entry Operator** (National Health Mission - ₹25,000 / month, New Delhi, Delhi)
  - **Social Media Manager** (PixelPlay Media - ₹35,000 / month, Bengaluru, Karnataka)
  - **Field Executive** (Urban Company - ₹28,000 / month)
  - Interactive cards with direct navigation to job details.

### 2. Job / Gig Details Screen (Exact Image Match)
- **Top Navigation**: iOS chevron back button, dynamic heart (saved jobs), and native share trigger.
- **Company Header**: Verified UrbanCompany badge ("UC"), category and location.
- **Job Overview**: Full description and requirements.
- **2x2 Specification Grid**:
  - Experience: 0 - 2 years
  - Qualification: Any Graduate
  - Location: Bengaluru, Karnataka
  - Openings: 50
- **Key Responsibilities**: Bullet points for day-to-day duties.
- **Perks & Benefits**:
  - Health Insurance
  - Travel Allowance
  - Performance Incentives
  - Growth Opportunities
- **Sticky Cupertino CTA**: Coral orange "Apply Now" button with deadline indicator ("Applications close on 30 Apr 2025") and interactive application sheet.

### 3. Profile Screen (Exact Image Match)
- **User Header**: Profile avatar with edit pencil badge, **Arjun Mehta**, and emerald "• Open to opportunities" status.
- **Rating & Reviews**: ⭐ 4.8 (32 reviews) & 📍 Bengaluru, Karnataka.
- **Bio & Skills**: Marketing professional bio and interactive skill pills.
- **3 Stat Counters**:
  - 24 Completed Tasks
  - 4.8 Average Rating
  - 12 Happy Clients
- **Top Performer Trophy Banner**: Highlighting top 10% performers on Dohive.
- **Apple Inset Grouped Menu**:
  - 📄 My Applications
  - 🤍 Saved Jobs
  - 💳 Payment & Earnings (with Wallet & Instant UPI Withdrawal)
  - ⚙️ Settings
  - ❓ Help & Support

### 4. Post Work / Hire Someone Screen (Center Orange '+' Button)
- Directly addresses: *"people can post there work and other people can do that who need money"*.
- Modal & screen to post title, pay, budget frequency (per task, per day, per month), category, location, and responsibilities.
- Broadcasts the task live to the Dohive feed and syncs to Firebase.

---

## 🔥 Firebase Integration

The application contains full Firebase Firestore and Auth readiness in `lib/services/firebase_service.dart`:
- **Dual-Mode Engine**: Operates with zero configuration out-of-the-box (using rich local persistence and mock data) and seamlessly connects to your Firebase project once configured.
- **Collections**:
  - `jobs`: Stores all jobs, gigs, categories, and custom-posted work.
  - `applications`: Tracks job applications, candidate notes, and review status.

To connect to your own Firebase project:
```bash
flutterfire configure
```

---

## 🚀 Running the App

### Work assignment

On a **Post Work** listing, workers can express interest and follow its status in
**Activity → My Work**. The poster opens **Activity → Work I Posted**, selects
one worker, and marks the task completed when it is done.

The Firestore rules are in `firestore.rules`. They limit expressions of
interest to the worker and poster, enforce a single assignment, and preserve
assigned work in both users' history. The Home screen leads with Find Work and
Post Work, and Manage Post opens the newly published listing.

### Government exam alerts

Users can turn on **Government Exam Updates** under **Profile → Settings**.
The setting starts off and is saved per account. Openings published since the
current opt-in appear under the notification bell. Android and iOS can also
receive phone notifications after the user grants device permission. The
regular Government Jobs listings remain available to everyone in the app.

The merged `firestore.rules` limits notification access to opted-in accounts.
Preferences and device registrations use authenticated callable functions, and
only the server creates notices. Deploy rules with
`firebase deploy --only firestore:rules --project dohive-c3760`.

From the project directory, install the locked dependencies with
`npm --prefix functions ci` on Node 22, then deploy the alerts codebase with
`firebase deploy --only functions:govt-alerts --project dohive-c3760`. The
government publish form uses the callable and
checks the verified Firebase Auth phone against the existing admin allowlist.
Deploy the updated rules and functions before distributing the admin interface.
The `manageListing` callable edits, closes, hides, and reopens listings. Edits
update the existing government notice without publishing a new alert.
The profile rules give users access to their own review reason and give
verified administrators access to the KYC queue.
Keep writes to the existing `admins` and `config/admins` records restricted
to trusted admins.
For iOS push, enable Push Notifications for the signed app and configure its
APNs authentication key in Firebase Cloud Messaging. Web uses the in-app
notification list. Firestore rules and hosting are deployed separately.

### Web (Chrome / Edge):
```bash
flutter run -d edge
# or
flutter run -d chrome
```

### Windows Desktop:
```bash
flutter run -d windows
```

### iOS / Android:
```bash
flutter run -d ios
# or
flutter run -d android
```
