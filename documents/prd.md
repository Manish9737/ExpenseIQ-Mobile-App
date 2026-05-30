# Product Requirement Document (PRD)
## Project Name: ExpenseIQ SaaS
## Document Version: 1.0.0
## Date: 2026-05-30

---

## 1. Executive Summary & Product Vision

### 1.1 SaaS Product Vision
ExpenseIQ is designed to evolve from a simple mobile expense tracker into an **AI-powered multi-tenant Software-as-a-Service (SaaS) financial management ecosystem**. It empowers individuals, families, freelancers, students, and small businesses to monitor, analyze, and optimize their monetary cash flows in real-time.

By combining intuitive micro-interactions, responsive cross-platform architectures (Flutter & React), and a secure serverless backend infrastructure (Supabase), ExpenseIQ serves as a single source of financial truth. Tying these foundations together are advanced machine learning microservices—incorporating Optical Character Recognition (OCR) receipt parsing, NLP-driven voice entries, financial forecast indices, and automated savings advisor triggers.

### 1.2 Strategic Positioning
Traditional personal finance tools are either overly basic (capturing manual ledger rows only) or too complex (cluttered enterprise accounting systems). ExpenseIQ targets the sweet spot:

```
[Basic Ledger Apps] <------ (EXPENSEIQ SaaS Sweet Spot) ------> [Enterprise Accounting]
  (Manual only,                (AI-driven OCR, Voice,              (Overwhelming UI,
   Zero Intelligence)           Family & Teams, Multi-device)        High Setup Cost)
```

ExpenseIQ uniquely leverages **Row-Level Security (RLS)**, secure **SaaS subscription tiers**, and high-fidelity visual aesthetics to deliver a high-quality product suited for global finance tracking.

---

## 2. SaaS Release Roadmap & Phase Planning

```mermaid
timeline
    title ExpenseIQ SaaS Release Phases
    Phase 1 : MVP Core Essentials : Auth & Profiles : Income & Expense Logs : Dashboard Metrics : Export PDFs & CSVs
    Phase 2 : Premium AI Upgrades : AI Financial Forecasts : OCR Receipt Scans : NLP Voice Transactions
    Phase 3 : Collaborative Finance : Family Workspaces : Shared Budget Allocations : Shared Savings Goals
    Phase 4 : Business & Teams : Multi-tenant Approvals : Reimbursement Workflows : Audit Logs & Analytics
```

### 2.1 Phase 1 – MVP Core Essentials (Target: Launch in 30–45 days)
The primary objective of the MVP is to lay down robust user session frameworks and clean, manual bookkeeping features.
* **Authentication Modules:**
  * Secure email-and-password registers.
  * Verified Google Single Sign-On (SSO) OAuth integrations.
  * One-Time Password (OTP) verification routines.
  * Persistent local session managers with fast network recovery.
* **User Settings & Profiles:**
  * Customizable profiles (Avatar URLs, Names, Roles).
  * Multi-currency preference symbols ($, €, ₹, £, ¥).
  * Theme toggle controllers (Vibrant Dark Mode and Premium Light Mode).
* **Income & Expense Bookkeeping:**
  * Manual records addition, modifications, and deletions.
  * Custom Category creation with HEX color indicators and Material Icons mapping.
* **Smart Dashboard Analytics:**
  * Net wallet balance calculations (`Monthly Budget + Total Incomes - Total Expenses`).
  * Horizontal scroll milestone goals progress cards.
  * Dynamic budget limits breach indicators.
  * Interactive transactional ledger logs.
* **Reports and Exports:**
  * Categorized Pie Charts, Bar Charts, and Cashflow timelines.
  * Structural PDF and spreadsheet CSV compilation exports.

### 2.2 Phase 2 – Premium AI Upgrades (Target: Launch in 60–90 days)
Introduces machine learning elements to remove manual transactional entry friction and offer strategic value:
* **AI Financial Forecasts & Insights:**
  * Machine learning models analyzing historical transaction velocity to predict monthly overruns and outline savings targets.
* **OCR Receipt Scanner:**
  * High-accuracy camera scans extracting Merchant, Total Amount, Date, and Category from physical bills, auto-populating transaction models in 3 seconds.
* **NLP Voice Expense Entry:**
  * Text-to-speech engine translating natural speech (e.g., *"Spent 500 rupees on dinner with friends"*) into structured database records automatically.

### 2.3 Phase 3 – Collaborative Family Finance (Target: Launch in 90–120 days)
Shifts from single-tenant personal use to a collaborative collaborative multi-member workspace model:
* **Shared Family Workspaces:**
  * Family heads can invite up to 5 members (spouse, children, parents).
  * Shared transactional pools, real-time shared budget envelopes, and collaborative goals (e.g., *"Family Vacation Fund"*).
  * Dynamic workspace switching without logging out.

### 2.4 Phase 4 – Business & Teams Edition (Target: Launch in 120–180 days)
Adapts the SaaS infrastructure to support micro-merchants, freelancers, and startups:
* **Corporate Team Management:**
  * Corporate structure mapping (Departments, Teams, Hierarchies).
  * Multi-tier expense approval workflows (Employee submits -> Manager approves -> Finance reconciles).
  * Professional audit logs tracking every change for tax compliance.

---

## 3. SaaS Monetization & Business Model

To sustain scalability and cover operational costs (OCR processing, LLM analytics, storage), ExpenseIQ implements a tiered SaaS subscription structure:

| Subscription Tier | Pricing (INR) | Primary Target | Feature Boundaries |
| :--- | :--- | :--- | :--- |
| **Free Plan** | ₹0 / Forever | Students, Beginners | Max 100 manual transactions/month, basic reports, single-device session. |
| **Pro Plan** | ₹99/mo or ₹999/yr | Freelancers, Professionals | Unlimited transactions, multi-device sync, OCR scans (50/mo), AI forecasts, PDF/CSV exports, goals. |
| **Family Plan** | ₹199/mo | Families, Housemates | Everything in Pro + up to 6 members, shared workspaces, shared goal contributions. |
| **Business Plan** | ₹499/mo per seat | Micro-businesses, Startups | Multi-tenant dashboards, expense approvals, departments, audit logs, unlimited OCR, advanced analytics. |

---

## 4. User Stories & Persona Profiling

### 4.1 Target Personas
1. **Aarav (20, Student):** Wants to track pocket money and restrict fast-food expenses. Needs a free, modern dark-mode application.
2. **Priya (28, Freelance Designer):** Tracks multiple client income payments, project expenses, tax deductions. Needs Pro plan with CSV exports.
3. **The Sharma Family (Spouse, two teenagers):** Needs to pool home expenses, monitor children's grocery spends, and save together for a summer trip. Needs Family Plan.
4. **Vikram (35, Startup Founder):** Needs his 5 employees to scan meal receipts and request reimbursements directly. Needs Business Plan.

### 4.2 Core User Stories (Agile Framework)

* **US-101 (User Auth):** As a user, I want to sign in with my Google account so that I don't have to remember another set of credentials.
* **US-201 (Expense Log):** As a student, I want to assign a transaction to a specific category so that I can see exactly how much money I spend on food versus transport.
* **US-301 (Receipt Scan):** As a busy freelancer, I want to snap a photo of my dinner bill and let the app extract details, so I don't have to type transactions manually.
* **US-401 (Collaborative Budget):** As a parent, I want to set a shared budget limit for our monthly grocery category so that any family member's grocery spend deducts from the same cap and alerts us at 80% utilization.
* **US-501 (Business Reimbursement):** As an employee, I want to submit a scanned business travel expense so that my manager receives an immediate dashboard approval request.

---

## 5. Functional & Non-Functional Specifications

### 5.1 Comprehensive Functional Requirements Matrix
* **FR-1.1 (Auth):** The system must authenticate users via Supabase Auth using Email, Google OAuth, and OTP.
* **FR-2.1 (Categories):** Users must be able to assign hex colors and icon keys to transaction categories.
* **FR-3.1 (Limits):** If an expense exceeds 80% of a category's monthly budget, a system notification must trigger reactively.
* **FR-4.1 (OCR):** The backend must process base64 images, run OCR parsing, and return clean JSON payloads containing merchant, date, and amount fields.

### 5.2 Non-Functional System Requirements (Quality Attributes)
* **NFR-1.1 (Security):** All database tables must enforce Row-Level Security (RLS). No user can query rows where `user_id != auth.uid()` unless workspace membership permissions are explicitly granted in the database.
* **NFR-2.1 (Performance):** Dashboard metrics calculations must execute in under 300ms.
* **NFR-3.1 (Availability):** Core database clusters must deliver 99.99% uptime utilizing Supabase's multi-zone replication.
* **NFR-4.1 (Accessibility):** The UI must conform to WCAG 2.1 AA standards (minimum color contrast ratios of 4.5:1).

---

## 6. SaaS Metrics & Key Performance Indicators (KPIs)

To track business health and application adoption, the admin console must aggregate:
1. **MRR & ARR (Monthly/Annual Recurring Revenue):** Track SaaS tier conversion velocities.
2. **LTV to CAC Ratio:** Customer Lifetime Value vs. Customer Acquisition Cost (Target > 3:1).
3. **Churn Rate:** Percentage of premium users canceling subscriptions monthly (Target < 2.5%).
4. **DAU/MAU Ratio:** Daily Active Users to Monthly Active Users to measure daily engagement.
5. **OCR and AI API Latency:** Performance benchmarks to ensure swift AI responses.
