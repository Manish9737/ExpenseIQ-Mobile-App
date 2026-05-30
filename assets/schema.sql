-- PostgreSQL Database Schema for Finora (Income & Expense Tracker)
-- Paste this script directly into the Supabase SQL Editor to initialize your database structure, triggers, and Row Level Security (RLS) policies.

-- 1. Profiles Table (extends auth.users)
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

-- 2. Categories Table
CREATE TABLE IF NOT EXISTS public.categories (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE, -- NULL means system-defined default categories
    name TEXT NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
    icon TEXT NOT NULL, -- Icon identifier (e.g. material icon name or emoji)
    color TEXT NOT NULL, -- Hex color code (e.g. #EF4444)
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- 3. Transactions Table
CREATE TABLE IF NOT EXISTS public.transactions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    category_id UUID REFERENCES public.categories(id) ON DELETE SET NULL,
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

-- 4. Budgets Table
CREATE TABLE IF NOT EXISTS public.budgets (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    category_id UUID REFERENCES public.categories(id) ON DELETE CASCADE, -- NULL means overall monthly budget
    amount NUMERIC(12, 2) NOT NULL CHECK (amount >= 0),
    period TEXT DEFAULT 'monthly' CHECK (period IN ('weekly', 'monthly', 'yearly')),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- 5. Financial Goals Table
CREATE TABLE IF NOT EXISTS public.goals (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    name TEXT NOT NULL,
    target_amount NUMERIC(12, 2) NOT NULL CHECK (target_amount > 0),
    current_amount NUMERIC(12, 2) DEFAULT 0.00 NOT NULL CHECK (current_amount >= 0),
    deadline DATE NOT NULL,
    status TEXT DEFAULT 'active' CHECK (status IN ('active', 'achieved', 'paused')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- 6. Notifications Table
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('budget_alert', 'goal_reminder', 'bill_reminder', 'monthly_summary', 'system')),
    is_read BOOLEAN DEFAULT FALSE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- Enable Row Level Security (RLS) on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- -------------------------------------------------------------
-- Policies (Ensure users can only view and edit their own data)
-- -------------------------------------------------------------

-- -------------------------------------------------------------
-- Admin security definer function & Policies
-- -------------------------------------------------------------

-- Security helper function to check if the current user is an admin
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND role = 'admin'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Profiles Policies
-- Profiles Policies
DROP POLICY IF EXISTS "Users can view all profiles if admin or own profile" ON public.profiles;
CREATE POLICY "Users can view all profiles if admin or own profile" ON public.profiles FOR SELECT USING (auth.uid() = id OR public.is_admin());
DROP POLICY IF EXISTS "Users can update all profiles if admin or own profile" ON public.profiles;
CREATE POLICY "Users can update all profiles if admin or own profile" ON public.profiles FOR UPDATE USING (auth.uid() = id OR public.is_admin());

-- Categories Policies
DROP POLICY IF EXISTS "Users can view all categories if admin or own categories" ON public.categories;
CREATE POLICY "Users can view all categories if admin or own categories" ON public.categories FOR SELECT USING (user_id IS NULL OR auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can insert all categories if admin or own categories" ON public.categories;
CREATE POLICY "Users can insert all categories if admin or own categories" ON public.categories FOR INSERT WITH CHECK (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can update all categories if admin or own categories" ON public.categories;
CREATE POLICY "Users can update all categories if admin or own categories" ON public.categories FOR UPDATE USING (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can delete all categories if admin or own categories" ON public.categories;
CREATE POLICY "Users can delete all categories if admin or own categories" ON public.categories FOR DELETE USING (auth.uid() = user_id OR public.is_admin());

-- Transactions Policies
DROP POLICY IF EXISTS "Users can view all transactions if admin or own transactions" ON public.transactions;
CREATE POLICY "Users can view all transactions if admin or own transactions" ON public.transactions FOR SELECT USING (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can insert all transactions if admin or own transactions" ON public.transactions;
CREATE POLICY "Users can insert all transactions if admin or own transactions" ON public.transactions FOR INSERT WITH CHECK (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can update all transactions if admin or own transactions" ON public.transactions;
CREATE POLICY "Users can update all transactions if admin or own transactions" ON public.transactions FOR UPDATE USING (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can delete all transactions if admin or own transactions" ON public.transactions;
CREATE POLICY "Users can delete all transactions if admin or own transactions" ON public.transactions FOR DELETE USING (auth.uid() = user_id OR public.is_admin());

-- Budgets Policies
DROP POLICY IF EXISTS "Users can view all budgets if admin or own budgets" ON public.budgets;
CREATE POLICY "Users can view all budgets if admin or own budgets" ON public.budgets FOR SELECT USING (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can insert all budgets if admin or own budgets" ON public.budgets;
CREATE POLICY "Users can insert all budgets if admin or own budgets" ON public.budgets FOR INSERT WITH CHECK (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can update all budgets if admin or own budgets" ON public.budgets;
CREATE POLICY "Users can update all budgets if admin or own budgets" ON public.budgets FOR UPDATE USING (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can delete all budgets if admin or own budgets" ON public.budgets;
CREATE POLICY "Users can delete all budgets if admin or own budgets" ON public.budgets FOR DELETE USING (auth.uid() = user_id OR public.is_admin());

-- Goals Policies
DROP POLICY IF EXISTS "Users can view all goals if admin or own goals" ON public.goals;
CREATE POLICY "Users can view all goals if admin or own goals" ON public.goals FOR SELECT USING (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can insert all goals if admin or own goals" ON public.goals;
CREATE POLICY "Users can insert all goals if admin or own goals" ON public.goals FOR INSERT WITH CHECK (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can update all goals if admin or own goals" ON public.goals;
CREATE POLICY "Users can update all goals if admin or own goals" ON public.goals FOR UPDATE USING (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can delete all goals if admin or own goals" ON public.goals;
CREATE POLICY "Users can delete all goals if admin or own goals" ON public.goals FOR DELETE USING (auth.uid() = user_id OR public.is_admin());

-- Notifications Policies
DROP POLICY IF EXISTS "Users can view all notifications if admin or own notifications" ON public.notifications;
CREATE POLICY "Users can view all notifications if admin or own notifications" ON public.notifications FOR SELECT USING (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can insert all notifications if admin or own notifications" ON public.notifications;
CREATE POLICY "Users can insert all notifications if admin or own notifications" ON public.notifications FOR INSERT WITH CHECK (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can update all notifications if admin or own notifications" ON public.notifications;
CREATE POLICY "Users can update all notifications if admin or own notifications" ON public.notifications FOR UPDATE USING (auth.uid() = user_id OR public.is_admin());
DROP POLICY IF EXISTS "Users can delete all notifications if admin or own notifications" ON public.notifications;
CREATE POLICY "Users can delete all notifications if admin or own notifications" ON public.notifications FOR DELETE USING (auth.uid() = user_id OR public.is_admin());


-- -------------------------------------------------------------
-- Triggers (Automatically handle profile creation on signup)
-- -------------------------------------------------------------

-- Trigger: Auto-create Profile and Default Categories on Signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, email, name, avatar_url, currency_preference, language_preference, theme_preference, monthly_budget, role)
    VALUES (
        new.id,
        new.email,
        COALESCE(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1)),
        new.raw_user_meta_data->>'avatar_url',
        'USD',
        'en',
        'dark',
        0.00,
        COALESCE(new.raw_user_meta_data->>'role', 'user')
    );
    
    -- Insert default user categories
    INSERT INTO public.categories (user_id, name, type, icon, color) VALUES
    (new.id, 'Salary', 'income', 'work', '#10B981'),
    (new.id, 'Freelance', 'income', 'computer', '#3B82F6'),
    (new.id, 'Investments', 'income', 'trending_up', '#8B5CF6'),
    (new.id, 'Food', 'expense', 'restaurant', '#EF4444'),
    (new.id, 'Rent', 'expense', 'home', '#F59E0B'),
    (new.id, 'Shopping', 'expense', 'shopping_bag', '#EC4899'),
    (new.id, 'Travel', 'expense', 'flight', '#06B6D4'),
    (new.id, 'Bills', 'expense', 'receipt_long', '#64748B'),
    (new.id, 'Entertainment', 'expense', 'sports_esports', '#8B5CF6');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Drop trigger if exists and recreate
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
