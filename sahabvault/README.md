# 🛡️ Sahab Vault (سحاب فولت) - Flutter Mobile Application

[![Flutter](https://img.shields.io/badge/Flutter-3.9.2+-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Supabase-2.5.0+-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com)
[![License](https://img.shields.io/badge/License-MIT-blue.svg?style=for-the-badge)](../LICENSE)
[![Security](https://img.shields.io/badge/Security-Zero--Knowledge-10B981?style=for-the-badge&logo=dependabot&logoColor=white)](#security--privacy-blueprint)
[![Local OCR](https://img.shields.io/badge/OCR-Google%20ML%20Kit-6366F1?style=for-the-badge)](https://developers.google.com/ml-kit)

Welcome to the official Flutter mobile client for **Sahab Vault**, an ultra-secure, premium, **zero-knowledge document wallet and compliance management application** designed to store, manage, and monitor critical personal identity and legal documents (Passports, Visas, Emirates IDs, Contracts) with complete privacy.

By utilizing **on-device AES-256-CBC encryption**, local machine learning for **Optical Character Recognition (OCR)**, and a secure decentralized cloud storage backend powered by **Supabase**, Sahab Vault guarantees that your private documents never leave your physical control in a readable format.

---

## 🌟 Core Pillars & Feature Suite

### 1. Zero-Knowledge Cryptographic Vault
* **On-Device Encrypter:** Files are encrypted locally using **AES-256-CBC** before transmission.
* **Hardware-Secured Keys:** Master keys are generated securely on-device using cryptographically secure random number generators and stored inside **iOS Keychain** or **Android Keystore** via `flutter_secure_storage`.
* **Zero Trust Cloud:** Supabase only stores the raw, encrypted `.enc` binary files. Neither Sahab Vault nor Supabase developers can decrypt or read your documents.

### 2. Intelligent On-Device OCR Engine
* **Local Machine Learning:** Powered by **Google ML Kit Text Recognition** to extract vital details fully on-device. No cloud APIs, no network uploads of unencrypted media.
* **Auto-Classification:** Automatically categorizes documents into **Passport, Visa, ID, Contract**, or **Other**.
* **Smart Parsing:** Intelligently extracts document numbers and expiry dates using optimized regular expression matching.

### 3. Smart Risk & Renewal Engine
* **Automated Audits:** Evaluates document risk levels based on time remaining to expiry:
  * <span style="color:#EF4444">🔴 **HIGH RISK:**</span> Expires in less than 30 days. Requires urgent renewal.
  * <span style="color:#F59E0B">🟡 **MEDIUM RISK:**</span> Expires in 30 to 90 days.
  * <span style="color:#10B981">🟢 **LOW RISK:**</span> Secure and valid.
* **Proactive Local Notifications:** Automatically schedules system alerts via `flutter_local_notifications` to warn you before a document expires.

### 4. Zero-Knowledge Offline Emergency Mode
* **Offline Resilience:** Caches critical document metadata and compliance risk parameters locally in encrypted system preferences (`shared_preferences`).
* **Emergency Access:** Allows instantaneous offline lookups of document numbers, statuses, and expiry timelines during crises or network dropouts, without exposing raw binaries.

### 5. Private On-Device AI Assistant
* **Local Conversational Querying:** An completely localized, offline-first compliance bot that processes database statistics locally.
* **Zero Cloud Latency & Total Privacy:** Answers complex natural language questions like *"What is my next expiring document?"*, *"How many documents are at risk?"*, or *"Show me my passport status"* without sending any keystrokes to external servers.

### 6. Ephemeral Cryptographic Sharing
* **Secure Tokenization:** Generates cryptographically signed, time-limited, read-only share links for single documents.
* **Row-Level Security (RLS):** Governed strictly by PostgreSQL RLS policies in Supabase, preventing access to expired tokens or unauthorized documents.

### 7. Premium UX & Biometric Defense
* **Biometric Locks:** Guarded by native biometric gates (**FaceID, TouchID, Android Fingerprint**) via `local_auth`.
* **Modern Fluid UI:** A visually stunning interface utilizing modern fluid design, micro-animations, theme-tailored transitions, and a curated HSL color palette.
* **Native Multi-Lingual Support:** Out-of-the-box localizations for English, Arabic (العربية), and Tamil (தமிழ்) using `easy_localization`.

---

## 📐 System Architecture & Cryptographic Flow

The following diagram illustrates the zero-knowledge security blueprint when a user uploads a new document:

```mermaid
sequenceDiagram
    autonumber
    actor User as 👤 User Device
    participant SEC as 🔑 Secure Storage
    participant AES as 🔒 On-Device AES Engine
    participant ML as 🧠 Google ML Kit
    participant DB as 📁 Supabase DB
    participant STO as 📦 Supabase Bucket

    User->>User: Selects document/photo (File Picker)
    User->>ML: Processes image locally
    ML-->>User: Returns Doc Type, Expiry, & Doc Number
    User->>SEC: Requests Master Key
    SEC-->>User: Returns 256-bit Key (derived on-device)
    User->>AES: Encrypts file bytes (AES-256-CBC)
    AES-->>User: Returns encrypted file (.enc) + IV
    User->>STO: Uploads encrypted .enc file (Zero-Knowledge)
    STO-->>User: Confirms storage path
    User->>DB: Stores encrypted path, IV, and OCR metadata
    Note over DB: Row-Level Security (RLS) protects rows
```

---

## 🛠️ Technology Stack & Dependencies

| Layer | Component / Library | Purpose |
| :--- | :--- | :--- |
| **Framework** | **Flutter SDK (v3.9.2+)** & **Dart** | Multi-platform compilation (iOS, Android, Web, Desktop) |
| **Backend / DB** | **Supabase** | Client Authentication, PostgreSQL database, Secure Storage buckets |
| **Encryption** | **`encrypt`** & **`cryptography`** | AES-256-CBC, secure key generation |
| **Key Custody** | **`flutter_secure_storage`** | Storage of master keys in hardware Keychains/Keystores |
| **Local AI & OCR**| **`google_mlkit_text_recognition`** | High-performance, offline text recognition and parsing |
| **Biometrics** | **`local_auth`** | Native biometric verification |
| **Notifications** | **`flutter_local_notifications`** | Time-based reminders for document renewals |
| **Localization** | **`easy_localization`** | Real-time English, Arabic, and Tamil translation |
| **Local Cache** | **`shared_preferences`** | Metadata cache for Emergency Offline Mode |

---

## 🗄️ Database Architecture (Supabase SQL)

Sahab Vault operates under a secure relational schema inside Supabase. The backend is configured to automatically initialize user profiles and user preferences upon registration using PostgreSQL triggers.

```sql
-- 1. PROFILES TABLE
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid references auth.users(id) on delete cascade not null primary key,
  full_name text,
  residency_country text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- 2. USER SETTINGS TABLE
CREATE TABLE IF NOT EXISTS public.user_settings (
  user_id uuid references auth.users(id) on delete cascade not null primary key,
  language text default 'en',
  biometric_enabled boolean default false,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);
ALTER TABLE public.user_settings ENABLE ROW LEVEL SECURITY;

-- 3. DOCUMENTS TABLE
CREATE TABLE IF NOT EXISTS public.documents (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users(id) on delete cascade not null,
  file_name text not null,
  file_path text not null,
  doc_type text default 'OTHER',
  doc_number text,
  is_encrypted boolean default true,
  encryption_iv text not null,
  encryption_algo text default 'AES-256-CBC',
  key_version int default 1,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);
ALTER TABLE public.documents ENABLE ROW LEVEL SECURITY;

-- 4. COMPLIANCE RECORDS TABLE
CREATE TABLE IF NOT EXISTS public.compliance_records (
  id uuid default gen_random_uuid() primary key,
  doc_id uuid references public.documents(id) on delete cascade not null,
  user_id uuid references auth.users(id) on delete cascade not null,
  expiry_date timestamp with time zone,
  risk_level text default 'LOW',
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);
ALTER TABLE public.compliance_records ENABLE ROW LEVEL SECURITY;

-- 5. SHARE TOKENS TABLE (Time-limited, Ephemeral Links)
CREATE TABLE IF NOT EXISTS public.share_tokens (
  id uuid default gen_random_uuid() primary key,
  doc_id uuid references public.documents(id) on delete cascade not null,
  user_id uuid references auth.users(id) on delete cascade not null,
  token text unique not null,
  expires_at timestamp with time zone not null,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);
ALTER TABLE public.share_tokens ENABLE ROW LEVEL SECURITY;
```

### Row Level Security (RLS) Policies
Every table is locked down so users can only perform CRUD operations on their own data:
```sql
CREATE POLICY "Users can manage their own documents" ON public.documents
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own compliance data" ON public.compliance_records
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Owner can manage their share tokens" ON public.share_tokens
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Public can read valid tokens" ON public.share_tokens
  FOR SELECT USING (expires_at > now());
```

---

## 📁 Repository Structure

Sahab Vault follows a highly structured, scalable **feature-first architecture**:

```
sahabvault/
├── assets/
│   ├── translations/          # Real-time multi-lingual translations (en, ar, ta)
│   └── icon.png               # Launcher and branding icon
├── database_setup.sql         # SQL migration scripts for Supabase SQL Editor
├── lib/
│   ├── main.dart              # Main application entry point
│   ├── core/                  # Core modules, shared across features
│   │   ├── constants/         # App-wide global constants
│   │   ├── services/          # Business logic engines (Encryption, ML OCR, Sharing)
│   │   ├── theme/             # Premium brand aesthetics and color definitions
│   │   └── utils/             # Helper utilities
│   ├── features/              # Feature modules (isolated code bases)
│   │   ├── ai_document/       # Local AI processing screens
│   │   ├── assistant/         # Local compliance conversational bot
│   │   ├── auth/              # Secure sign-in and biometric gating
│   │   ├── dashboard/         # Main statistics and analytics hub
│   │   ├── emergency/         # Zero-knowledge offline emergency screen
│   │   ├── splash/            # Animated splash sequence
│   │   └── vault/             # Secure document listing, actions, and uploads
│   └── shared/                # Globally reusable UI components
│       └── widgets/           # Animated list tiles, cards, and risk badges
└── test/                      # Unit and widget testing suite
```

---

## 🚀 Installation & Local Development

Follow these steps to configure Sahab Vault locally:

### Prerequisites
* [Flutter SDK](https://docs.flutter.dev/get-started/install) (`v3.9.2` or later recommended)
* [Dart SDK](https://dart.dev/get-started)
* A [Supabase Account](https://supabase.com) and Project
* Target emulator or physical device configured (iOS/Android/Desktop)

### 1. Clone the Project
```bash
git clone https://github.com/yourusername/sahabvault.git
cd sahabvault/sahabvault
```

### 2. Configure Backend (Supabase)
1. Go to your **Supabase Workspace** and select your project.
2. Open the **SQL Editor** from the left navigation panel.
3. Paste the contents of [`database_setup.sql`](database_setup.sql) and run it. This creates the profiles, settings, document tables, and registers the triggers.
4. Create a storage bucket called `documents` and configure its access to require authenticated user policies.

### 3. Configure Local Credentials
Create a `.env` file or define your Supabase credentials in `lib/core/constants/secrets.dart` (or your chosen environment configuration mechanism):
```dart
class AppSecrets {
  static const supabaseUrl = 'YOUR_SUPABASE_PROJECT_URL';
  static const supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
}
```

### 4. Install Dependencies
```bash
flutter pub get
```

### 5. Generate Multi-lingual Assets (If needed)
```bash
flutter pub run easy_localization:generate
```

### 6. Run the Application
```bash
# Run in debug mode on active device
flutter run
```

---

## 🔒 Security & Privacy Blueprint

Sahab Vault's security model is designed using industry-standard zero-knowledge compliance protocols:

* **Cryptographic Strength:** AES-256 is the standard used by governments to protect top-secret data. By executing CBC (Cipher Block Chaining) with a unique randomly-generated Initialization Vector (IV) for every file, identical files will always yield completely different ciphertexts.
* **On-Device Key Management:** The master key is generated strictly inside the application using a cryptographically secure pseudorandom number generator (CSPRNG). This key is never transmitted to the network or written to unencrypted storage.
* **Zero-Knowledge Backend:** Even in the case of a complete database breach at Supabase, the attacker would only acquire high-entropy, encrypted `.enc` blobs and isolated metadata dates. Without the physical device and its secure hardware storage, decrypting files is mathematically impossible.

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🤝 Contributing

Contributions to improve security, localization, and OCR capabilities are welcome! Please open an issue or submit a pull request with details of your proposed change.

---

*Made with 💙 and 🛡️ by the Sahab Vault team.*
