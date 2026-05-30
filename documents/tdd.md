# Technical Design Document (TDD)
## Project Name: ExpenseIQ SaaS
## Document Version: 1.0.0
## Date: 2026-05-30

---

## 1. Architectural System Overview

ExpenseIQ SaaS utilizes a decoupled, modern multi-tier cloud architecture designed to deliver low-latency visual micro-interactions and high-density transactional processing. The system separates the presentation layers from the database and processing nodes using a secure, serverless BaaS infrastructure:

```
┌─────────────────────────────────┐        ┌─────────────────────────────────┐
│     Flutter Mobile Client       │        │    Vite React Admin Panel       │
│  (Dart, Riverpod, Presentation) │        │ (JS, Tailwind, Context, Admin)  │
└────────────────┬────────────────┘        └────────────────┬────────────────┘
                 │                                          │
                 └───────────────────┐  ┌───────────────────┘
                                     ▼  ▼
                     ┌─────────────────────────────────┐
                     │      Supabase BaaS Gateway      │
                     │  (App URL API, HTTPS, REST REST)│
                     └───────────────┬─────────────────┘
                                     │
         ┌───────────────────────────┼───────────────────────────┐
         ▼                           ▼                           ▼
┌──────────────────┐       ┌──────────────────┐        ┌──────────────────┐
│  Supabase Auth   │       │ PostgreSQL DB    │        │ Supabase Storage │
│ (SSO OAuth, JWT) │       │ (RLS, Triggers)  │        │ (Avatars Bucket) │
└──────────────────┘       └─────────┬────────┘        └──────────────────┘
                                     │
                                     ▼
                        ┌──────────────────────────┐
                        │    Supabase Edge Nodes   │
                        │(Stripe, OCR Scanner, AI) │
                        └──────────────────────────┘
```

---

## 2. Frontend Flutter Client Architecture

The mobile application is written in **Dart** utilizing **Flutter SDK** and implements **Clean Architecture** patterns separated into four distinct modular layers:

```
[Presentation Layer: Widgets & Riverpod Providers]
                     │
                     ▼
[Domain / Business Layer: Models & Abstract Repositories]
                     │
                     ▼
[Data Layer: Supabase API, Mock fallbacks, SharedPreferences]
                     │
                     ▼
[Core Infrastructure Layer: Theme, Services, Network, Alarms]
```

### 2.1 Layer Breakdown
1. **Presentation Layer (`lib/features/`):**
   * **Widgets & Screens:** Pure structural UI components designed with modern glassmorphism aesthetics (using custom HSL palettes and blur settings).
   * **Riverpod State Management:** Decoupled states using `StateNotifier` and `FutureProvider`. Widgets subscribe to providers (e.g. `authStateProvider`, `notificationsProvider`), ensuring automated rebuilds when underlying data updates.
2. **Domain / Business Layer (`lib/core/models/` & `lib/core/services/`):**
   * **Domain Models:** Data structures containing JSON serialization adapters (e.g., `UserProfile`, `Transaction`, `Budget`, `AppNotification`).
   * **Abstract Repositories:** Interface classes defining API contract actions, ensuring the presentation layer is decoupled from concrete database implementations.
3. **Data Layer (`lib/core/services/`):**
   * **Supabase Repository (`SupabaseFinanceRepository`):** Concrete implementation fetching, modifying, and streaming live Supabase tables over HTTPS.
   * **Mock Repository (`MockFinanceRepository`):** Sandbox fallback using persistent `SharedPreferences` to preserve absolute client operational integrity offline.
4. **Core Infrastructure Layer (`lib/core/`):**
   * Shared visual theme tokens, path utilities, local notification schedules, and network checking services.

---

## 3. Backend Serverless Architecture (Supabase)

Supabase serves as the backend engine, providing scalable, production-grade cloud modules:

### 3.1 Authentication & JWT Verification
* System authenticates sessions using **OAuth 2.0 (Google)**, standard **Email SignUp**, or **OTP verification**.
* Upon successful validation, Supabase issues a cryptographically signed **JSON Web Token (JWT)** to the client.
* The client passes this JWT inside the authorization header of every HTTPS query. The Postgres engine verifies the JWT signature before evaluating Row-Level Security rules.

### 3.2 Real-time Subscriptions WebSocket
* Enables live transactional synchronization. The admin panel broadcasts system alerts over standard WebSockets, and clients instantly capture payloads to update notification feeds without pulling database tables repeatedly.

### 3.3 Storage Buckets
* **`avatars` Bucket:** A public storage bucket. Images picked via the gallery are uploaded as binary buffers, returning unique public asset URLs.
* **`attachments` Bucket:** A private, encrypted bucket for scanned business receipts. Files are downloadable only by verified owners or managers.

### 3.4 Supabase Edge Functions
V8 engine serverless functions execute advanced processing:
* **`stripe-subscriptions`:** Integrates Razorpay/Stripe checkout APIs.
* **`ocr-scanner`:** Decodes images, calls Tesseract/Google Vision APIs, parses receipts, and returns clean transaction JSON objects.
* **`ai-advisor`:** Connects to Anthropic Claude/Gemini API endpoints, processes past ledger speeds, and drafts contextual budget recommendations.

---

## 4. Database Schema & RLS Policies Design

The PostgreSQL database enforces standard multi-tenant separation using **Row-Level Security (RLS)**. RLS blocks any CRUD queries that fail owner verification:

### 4.1 Global Administrative Verification Helper
```sql
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND role = 'admin'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
```

### 4.2 Core Relational RLS Policies Matrix

* **Profiles Access Control:**
  * Select/Update: Allows users to query/edit their own rows, or administrators to manage settings globally.
  ```sql
  CREATE POLICY "Profiles access" ON public.profiles FOR ALL USING (auth.uid() = id OR public.is_admin());
  ```
* **Transactional Ledger Isolation:**
  * Ensures transaction registers are completely isolated per account user.
  ```sql
  CREATE POLICY "Transactions isolation" ON public.transactions FOR ALL USING (auth.uid() = user_id OR public.is_admin());
  ```
* **Budgets Configuration Control:**
  * Restricts budget creations, updates, and deletes to verified authenticated accounts.
  ```sql
  CREATE POLICY "Budgets controls" ON public.budgets FOR ALL USING (auth.uid() = user_id OR public.is_admin());
  ```
* **Real-time Notifications Broadcast Policies:**
  * Resolves RLS code `42501` by adding explicit `INSERT` and `DELETE` RLS constraints, empowering the admin portal to broadcast updates and users to mark feeds as read.
  ```sql
  CREATE POLICY "Notifications select" ON public.notifications FOR SELECT USING (auth.uid() = user_id OR public.is_admin());
  CREATE POLICY "Notifications insert" ON public.notifications FOR INSERT WITH CHECK (auth.uid() = user_id OR public.is_admin());
  CREATE POLICY "Notifications update" ON public.notifications FOR UPDATE USING (auth.uid() = user_id OR public.is_admin());
  CREATE POLICY "Notifications delete" ON public.notifications FOR DELETE USING (auth.uid() = user_id OR public.is_admin());
  ```

---

## 5. Advanced Machine Learning & AI Pipelines

ExpenseIQ integrates dynamic machine learning pipelines inside serverless edge clusters:

### 5.1 OCR Receipt Processing Pipeline
```
[Base64 Scanned Image Input] ──► [Post to Supabase Edge /ocr-scanner] ──► [Invoke Vision OCR Engine]
                                                                                │
                                                                                ▼
[Structured Ledger JSON] ◄── [Map category based on keywords] ◄── [Extract Date, Merchant, Amount]
```

### 5.2 Voice Transaction NLP Pipeline
1. User records a audio transcript (e.g. *"Spent 500 on dinner"*).
2. Edge function passes the text transcript to an LLM carrying simple, strict formatting instructions:
   ```json
   {
     "amount": 500.0,
     "type": "expense",
     "category": "Food",
     "notes": "Voice input: dinner"
   }
   ```
3. Mobile app receives the validated JSON payload and performs insertion immediately.

---

## 6. Security Protocols & Encryption

* **HTTPS/TLS Encryption:** All communications between client devices, admin portals, and Supabase endpoints utilize TLS 1.3 protocol.
* **Database At-Rest Encryption:** Relational disks are cryptographically encrypted using AES-256 standards managed by Supabase Cloud systems.
* **Encrypted Secrets Management:** Third-party OAuth tokens, Stripe API keys, Twilio details, and AI API endpoints are injected into Edge Environments using encrypted environment variables, never hardcoded in source control.
* **Row-Level Security (RLS) Auditing:** Automated unit tests perform continuous validation checks, testing unauthorized profile reads, cross-user budget deletions, and unauthenticated transaction queries.
