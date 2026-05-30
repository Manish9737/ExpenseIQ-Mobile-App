# Functional Requirement Document (FRD)
## Project Name: ExpenseIQ SaaS
## Document Version: 1.0.0
## Date: 2026-05-30

---

## 1. Introduction & Workflow Architecture

This document details the exact system behaviors, user interfaces, states, and data structures required to fulfill the business requirements established in the PRD. The application implements a highly visual architecture divided into **Standard Client Portals (Mobile/Web)** and **Administrative Audit Consoles (Web Admin)** connecting to a unified **Supabase BaaS Engine**.

---

## 2. Authentication & Session Workflows

### 2.1 Standard Email & Password Flow
```
[User Input Credentials] 
         │
         ▼
[Validate format client-side] ──(Invalid)──► [Display red border inline error]
         │
         ▼ (Valid)
[Invoke Supabase signInWithPassword()]
         │
         ├───(Error 400: User Not Found)──► [Display Toast: Account does not exist]
         ├───(Error 400: Bad Credentials)──► [Display Toast: Invalid password]
         │
         ▼ (Success: Session Generated)
[Write JWT to secure storage (Keychain/SharedPreferences)]
         │
         ▼
[Query public.profiles for Role / Prefs]
         │
         ▼
[Redirect to RootShell view]
```

### 2.2 Google Single Sign-On (SSO) OAuth Flow
1. User taps "Continue with Google" button.
2. Mobile app invokes `supabase.auth.signInWithOAuth()` with `OAuthProvider.google` and registers the deep link redirect URL: `io.finora.app://login-callback`.
3. System triggers custom browser sheet pointing to Google identity provider endpoint.
4. User selects Google account:
   * **If provider is not enabled in Supabase:** Supabase throws `400 Validation Failed: Unsupported provider` (user must enable Google in dashboard).
   * **If user authenticates successfully:** Auth server redirects back to `io.finora.app://login-callback` carrying session access tokens.
5. Deep Link controller captures callback intent inside `MainActivity` / `AppDelegate`, extracts authentication tokens, and transfers session control to Supabase client.
6. Supabase trigger `public.handle_new_user()` executes on the server under high privilege, inserting a profile record into `public.profiles` and provisioning default user categories.

### 2.3 One-Time Password (OTP) Auth Flow
1. User enters mobile number or email and requests verification token.
2. Backend calls `supabase.auth.signInWithOtp()`, sending a 6-digit numeric token via SMS (Twilio integration) or email.
3. User enters the token. If correct, the server authenticates the session; otherwise, it throws a validation token expiry exception.

---

## 3. Core Transactions & Ledger Management

### 3.1 Bookkeeping Transaction Flow (Add / Edit / Delete)
The transaction ledger manages financial entries in a relational layout:

| Step | User Action | System Action | Database Interaction |
| :--- | :--- | :--- | :--- |
| **1** | Taps Floating "+" Action button. | Renders frosted glass modal sheet. Spans keyboard focus automatically to primary amount field. | Fetch custom categories: `SELECT * FROM public.categories WHERE user_id = auth.uid() OR user_id IS NULL`. |
| **2** | Inputs Amount, Category, Date, and Notes. | Runs client-side validation (Amount must be > 0.00). | None. |
| **3** | Taps "Save Transaction". | Shows infinite progress spinner overlay. Prevents double-taps. | `INSERT INTO public.transactions (user_id, category_id, amount, type, date, notes) VALUES (...)`. |
| **4** | Success response received. | Displays Success SnackBar with dynamic currency indicator, increments `dataRefreshProvider`, pops bottom sheet. | None. |

### 3.2 Dynamic RLS Budget Alert Checker
Whenever an expense transaction is successfully inserted, the database triggers or local repository checks:
1. Query active budgets: `SELECT * FROM public.budgets WHERE user_id = auth.uid() AND category_id = input_category_id`.
2. Sum category expenses: `SELECT SUM(amount) FROM public.transactions WHERE user_id = auth.uid() AND category_id = input_category_id AND type = 'expense' AND date BETWEEN start_date AND end_date`.
3. Compare spending:
   * **If Total Spent >= Budget Amount:** Insert priority `'budget_alert'` notification into `public.notifications` (alerts user at 100% cap).
   * **If Total Spent >= Budget Amount * 0.8:** Insert priority warning notification (alerts user at 80% limit).

---

## 4. Reports & Data Analytics Engine

### 4.1 Daily, Weekly, and Monthly Aggregations
The Reports tab processes ledger records to output graphical visual breakdowns:
* **Income vs. Expense Timelines:** Bar charts mapping chronological net flows.
* **Categorized Spending Distribution:** Pie/Donut charts displaying expense shares.
* **Smart Filtering:** Dynamic controls allowing data filtering by specific custom ranges, categories, or payment methods.

```
[Fetch raw transaction dates] ──► [Normalize to active timezone] ──► [Group by Category]
                                                                          │
                                                                          ▼
[Render FlChart Line/Pie models] ◄── [Format values to Currency] ◄── [Aggregate sum amount]
```

### 4.2 Professional Data Exports Flow (PDF & CSV)
1. User navigates to Reports -> Export.
2. Selects export format (PDF for visual statements, CSV for spreadsheet accounting) and target date range.
3. System invokes local compilation workers:
   * **CSV Builder:** Compiles tabular string rows: `Date, Type, Category, Amount, Payment Method, Notes`.
   * **PDF Builder:** Uses `pdf` plugin to render a document featuring professional expense summaries, charts, and audit indexes.
4. Document writes to local device storage directories using `path_provider` permission pathways.
5. System triggers the native Share sheet to allow exporting files to external apps (WhatsApp, Drive, Gmail).

---

## 5. Subscription & SaaS Billing Gateway

### 5.1 Plan Upgrade and Stripe Checkout Workflows
1. User accesses Settings -> Upgrade Plan and selects a target subscription tier (e.g. Pro Plan, Family Plan).
2. Client invokes Supabase Edge Function `create-stripe-checkout`.
3. Edge Function authenticates the session, fetches the user's stripe customer profile (or creates one), and generates a Stripe Checkout session carrying price metadata.
4. Client receives `checkout_url` and launches an secure webview.
5. User completes payment details securely on Stripe hosts.
6. Stripe triggers a secure webhook:
   * Webhook verifies signature and processes payload.
   * `UPDATE public.subscriptions SET status = 'active', tier = 'pro', current_period_end = ... WHERE stripe_customer_id = ...`.
7. Mobile application receives the webhook success callback, triggers local session profile refreshes, and unlocks access to premium items (AI forecasts, receipt scanner).

---

## 6. Family Workspaces & Collaborative Invites

Collaborative bookkeeping enables family groups to track shared goals:

```
[Family Head: Creates Workspace] 
         │
         ▼
[Generate UUID Workspace + Insert public.family_workspaces]
         │
         ▼
[Enter Invitee Email -> Click Send Invite]
         │
         ▼
[Supabase Edge Function: Sends Invite Link via Email]
         │
         ▼
[Invitee Clicks Link -> Accepts Invitation]
         │
         ▼
[Insert row into public.workspace_members with role = 'member']
         │
         ▼
[Both users can now toggle Workspace Session on RootShell]
```

* **Shared Data Syncing:** When a workspace is active, RLS filters dynamically allow members to execute queries targeting the workspace's collective pool:
  * `CREATE POLICY "Members can view workspace transactions" ON public.transactions FOR SELECT USING (workspace_id IN (SELECT workspace_id FROM public.workspace_members WHERE user_id = auth.uid()));`

---

## 7. Business Approvals & Corporate Ledger

The corporate tier enables structural micro-merchant administration:
1. **Submit Expense Request:** An employee snaps a receipt, inputs business purpose, and clicks "Submit for Reimbursement".
2. **Pending Stage:** Request is logged in `public.transactions` with state `'pending_approval'`.
3. **Manager Dashboard Alert:** The designated department manager receives a real-time notification badge.
4. **Action Workflow:** Manager reviews the scanned receipt attachment, clicks **Approve** or **Reject**:
   * **Approve:** Transaction transitions to state `'approved'`. Reconciles ledger and queues payment reimbursement details.
   * **Reject:** Prompts for reason text, transitions transaction to `'rejected'`, and notifies the employee.
