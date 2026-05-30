# Database Design Document
## Project Name: ExpenseIQ SaaS
## Document Version: 1.0.0
## Date: 2026-05-30

---

## 1. Entity-Relationship Diagram (ERD)

The relational database architecture is designed to support high-density transactional isolation under multi-tenant environments:

```mermaid
erDiagram
    PROFILES ||--o{ TRANSACTIONS : owns
    PROFILES ||--o{ BUDGETS : configures
    PROFILES ||--o{ GOALS : saves
    PROFILES ||--o{ NOTIFICATIONS : receives
    PROFILES ||--o| SUBSCRIPTIONS : purchases
    
    CATEGORIES ||--o{ TRANSACTIONS : classifies
    CATEGORIES ||--o{ BUDGETS : targets
    
    FAMILY_WORKSPACES ||--o{ WORKSPACE_MEMBERS : contains
    PROFILES ||--o{ WORKSPACE_MEMBERS : joins
    
    FAMILY_WORKSPACES ||--o{ TRANSACTIONS : pools
    FAMILY_WORKSPACES ||--o{ BUDGETS : pools
    FAMILY_WORKSPACES ||--o{ GOALS : pools
    
    PROFILES {
        uuid id PK
        text name
        text email UK
        text phone
        text avatar_url
        text currency_preference
        text role
        numeric monthly_budget
        timestamp created_at
    }
    
    CATEGORIES {
        uuid id PK
        uuid user_id FK
        text name
        text type
        text icon
        text color
    }
    
    TRANSACTIONS {
        uuid id PK
        uuid user_id FK
        uuid category_id FK
        uuid workspace_id FK
        numeric amount
        text type
        timestamp date
        text notes
        text payment_method
    }
    
    BUDGETS {
        uuid id PK
        uuid user_id FK
        uuid category_id FK
        uuid workspace_id FK
        numeric amount
        date start_date
        date end_date
    }
    
    SUBSCRIPTIONS {
        uuid id PK
        uuid user_id FK
        text status
        text tier
        timestamp current_period_end
    }
```

---

## 2. Table Definitions & Database Schemas

### 2.1 Profiles Table
Extends the system table `auth.users`, storing rich application configuration meta:

```sql
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    name TEXT,
    email TEXT UNIQUE NOT NULL,
    phone TEXT,
    avatar_url TEXT,
    currency_preference TEXT DEFAULT 'USD',
    language_preference TEXT DEFAULT 'en',
    theme_preference TEXT DEFAULT 'dark',
    monthly_budget NUMERIC(12, 2) DEFAULT 0.00,
    role TEXT DEFAULT 'user' CHECK (role IN ('user', 'admin')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);
```

### 2.2 Subscriptions Table
Integrates with Stripe billing entities, tracking payment updates:

```sql
CREATE TABLE IF NOT EXISTS public.subscriptions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE UNIQUE NOT NULL,
    stripe_customer_id TEXT,
    stripe_subscription_id TEXT,
    status TEXT DEFAULT 'inactive' CHECK (status IN ('active', 'inactive', 'trialing', 'past_due', 'canceled')),
    tier TEXT DEFAULT 'free' CHECK (tier IN ('free', 'pro', 'family', 'business')),
    current_period_end TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);
```

### 2.3 Transactions Table
Stores individual expense and income cashflow records:

```sql
CREATE TABLE IF NOT EXISTS public.transactions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    category_id UUID REFERENCES public.categories(id) ON DELETE SET NULL,
    workspace_id UUID, -- For Phase 3 collaborative groups
    amount NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
    type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
    date TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    notes TEXT,
    payment_method TEXT DEFAULT 'Cash' CHECK (payment_method IN ('Cash', 'Card', 'UPI', 'Bank Transfer', 'Other')),
    attachment_url TEXT,
    is_recurring BOOLEAN DEFAULT FALSE NOT NULL,
    recurrence_period TEXT DEFAULT 'none' CHECK (recurrence_period IN ('none', 'daily', 'weekly', 'monthly', 'yearly')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);
```

### 2.4 Notifications Table
Stores alerts and budget-reach alerts:

```sql
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('budget_alert', 'goal_reminder', 'bill_reminder', 'monthly_summary', 'system')),
    is_read BOOLEAN DEFAULT FALSE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);
```

---

## 3. Database Triggers & Stored Procedures

### 3.1 Automated Profile Initialization Trigger
Whenever a new user registers on Supabase Auth, they are inserted into the profiles table and allocated their core starting categories automatically:

```sql
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    -- 1. Insert Profile
    INSERT INTO public.profiles (id, email, name, avatar_url, role)
    VALUES (
        new.id,
        new.email,
        COALESCE(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1)),
        new.raw_user_meta_data->>'avatar_url',
        COALESCE(new.raw_user_meta_data->>'role', 'user')
    );
    
    -- 2. Provision Default User Categories
    INSERT INTO public.categories (user_id, name, type, icon, color) VALUES
    (new.id, 'Salary', 'income', 'work', '#10B981'),
    (new.id, 'Freelance', 'income', 'computer', '#3B82F6'),
    (new.id, 'Food', 'expense', 'restaurant', '#EF4444'),
    (new.id, 'Rent', 'expense', 'home', '#F59E0B'),
    (new.id, 'Shopping', 'expense', 'shopping_bag', '#EC4899'),
    (new.id, 'Bills', 'expense', 'receipt_long', '#64748B');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Recreate trigger association
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
```
