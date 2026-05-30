# UI/UX Design Brief
## Project Name: ExpenseIQ SaaS
## Document Version: 1.0.0
## Date: 2026-05-30

---

## 1. Visual Branding System

ExpenseIQ's visual style represents a modern, forward-thinking approach to personal and business financial management. It uses clean, premium glassmorphism patterns, deep dark modes, harmonious visual hierarchies, and dynamic interactive feedback systems to deliver an outstanding user experience.

### 1.1 Core Branding Color System
The color system is built around curated HSL visual tokens, providing appropriate color contrast across themes and meeting WCAG accessibility ratios:

* **Primary Emerald (#10B981):** Matches wealth growth, positive cash flows, incomes, and milestone achievements.
* **Secondary Slate (#0F172A):** Provides the deep, obsidian dark mode canvas, representing high security and premium style.
* **Accent Royal Blue (#3B82F6):** Identifies active settings, milestone goal markers, custom budget progress indices, and visual focus points.
* **Semantic Red (#EF4444):** Identifies expenses, budget breaches, critical warning alerts, and account removals.

---

## 2. Visual Aesthetics & Styling Guidelines

### 2.1 Glassmorphism Specifications
ExpenseIQ leverages custom glassmorphic layout wrappers (frosted glass elements) to create depth and visual structure:

```
┌────────────────────────────────────────────────────────┐
│  Frosted Glass Container (GlassCard)                   │
│  ├── Blur Radius: 20px                                 │
│  ├── Background Opacity: Dark Theme 12% | Light Theme 5%│
│  └── Border Radius: 28px                               │
└────────────────────────────────────────────────────────┘
```

* **Dynamic Blur spot overlays:** Rich neon spots (glowing blobs) sit in the background behind cards, producing an organic depth-of-field look.
* **Glass borders:** Frosted containers are outlined by subtle 1px white borders at 8% opacity (`Colors.white12`) to separate stacked cards.

### 2.2 Core Typography Scales
Typography utilizes the clean **Inter** or **Outfit** typefaces from Google Fonts. Type hierarchies are strictly structured to optimize text scanning:

* **Giant Numbers Display:** `fontSize: 36`, `fontWeight: FontWeight.w800`, `letterSpacing: -1.0` (used for large wallet balances).
* **Headline Titles:** `fontSize: 22`, `fontWeight: FontWeight.w700`, `letterSpacing: -0.5`.
* **Sub-headers:** `fontSize: 14`, `fontWeight: FontWeight.w600`, `letterSpacing: 0.2`.
* **Micro Details:** `fontSize: 10`, `fontWeight: FontWeight.w700`, `letterSpacing: 0.5`, `uppercase: true` (used for card labels, priorities, and roles).

---

## 3. High-Fidelity UI/UX Components Design

### 3.1 Stable Equal-Width Bottom Navigation Menu
To ensure visual balance and prevent crowded icon overlap, the bottom menu uses a stable, equal-width layout:
* **Shifting Prevention:** Column containers occupy equal screen shares utilizing standard `Expanded` frameworks. Tapping items highlights them without shifting horizontal positions.
* **Premium Indicators:** Active selections are marked by an elegant `AppColors.primary` highlight on the icon and a tiny circular visual dot centered directly underneath the text label.
* **Floating Add Button:** Centered inside the nav bar, styled as a circular gradient container with a soft visual drop-shadow (`Color(0x336366F1)`).

### 3.2 Add Transaction Modal Sheets
* **Soft Input Transition:** Modal sheet opens from the bottom of the screen with a 20px blur card. Amounts default to focus with a large clear currency indicator matching settings.
* **Form Layout Scroll:** Modals use `SingleChildScrollView` to prevent keyboard overlap crashes, ensuring fields remain accessible on small devices.

---

## 4. Micro-Animations & Dynamic Feedback

* **Tap Scale Effects:** All premium buttons and interactive links are wrapped inside scale gesture detectors (`AnimatedButton`), triggering subtle scale down transitions on tap (`scale: 0.96`), providing physical-like feedback.
* **Live Progress Transitions:** Goal milestone progress indicators use animated interpolation. Tapping "Add Money" expands the linear progress bar with a smooth ease-in-out timeline.
* **Frosted Toasts:** Administrative alert toasts drop down or slide up with subtle fades, disappearing smoothly after 5 seconds.
