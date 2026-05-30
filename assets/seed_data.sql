-- SQL Script to Populate Seed Data for ExpenseIQ
-- Paste this script directly into your Supabase SQL Editor and click Run.
-- By default, it targets the most recently registered user in your Supabase Auth table.

DO $$
DECLARE
    v_user_id UUID;
    v_cat_salary_id UUID;
    v_cat_freelance_id UUID;
    v_cat_invest_id UUID;
    v_cat_food_id UUID;
    v_cat_rent_id UUID;
    v_cat_shop_id UUID;
    v_cat_travel_id UUID;
    v_cat_bills_id UUID;
    v_cat_ent_id UUID;
BEGIN
    -- 1. Identify the target user. 
    -- By default, this finds the most recently registered user in auth.users.
    -- If you want to seed a specific user, change the line below to: SELECT id INTO v_user_id FROM auth.users WHERE email = 'your-email@domain.com';
    SELECT id INTO v_user_id FROM auth.users ORDER BY created_at DESC LIMIT 1;
    
    IF v_user_id IS NULL THEN
        RAISE NOTICE 'No users found in auth.users. Please register an account in the app first.';
        RETURN;
    END IF;
    
    RAISE NOTICE 'Seeding data for user ID: %', v_user_id;

    -- 2. Make sure profile details exist
    INSERT INTO public.profiles (id, name, email, currency_preference, language_preference, theme_preference, monthly_budget)
    SELECT id, COALESCE(raw_user_meta_data->>'name', split_part(email, '@', 1)), email, 'USD', 'en', 'dark', 3500.00
    FROM auth.users
    WHERE id = v_user_id
    ON CONFLICT (id) DO UPDATE
    SET monthly_budget = 3500.00;

    -- 3. Provision Categories (if not already created by trigger)
    INSERT INTO public.categories (user_id, name, type, icon, color) VALUES
    (v_user_id, 'Salary', 'income', 'work', '#10B981'),
    (v_user_id, 'Freelance', 'income', 'computer', '#3B82F6'),
    (v_user_id, 'Investments', 'income', 'trending_up', '#8B5CF6'),
    (v_user_id, 'Food', 'expense', 'restaurant', '#EF4444'),
    (v_user_id, 'Rent', 'expense', 'home', '#F59E0B'),
    (v_user_id, 'Shopping', 'expense', 'shopping_bag', '#EC4899'),
    (v_user_id, 'Travel', 'expense', 'flight', '#06B6D4'),
    (v_user_id, 'Bills', 'expense', 'receipt_long', '#64748B'),
    (v_user_id, 'Entertainment', 'expense', 'sports_esports', '#A855F7')
    ON CONFLICT DO NOTHING;

    -- 4. Retrieve newly created or existing category UUIDs for dynamic binding
    SELECT id INTO v_cat_salary_id FROM public.categories WHERE user_id = v_user_id AND name = 'Salary' LIMIT 1;
    SELECT id INTO v_cat_freelance_id FROM public.categories WHERE user_id = v_user_id AND name = 'Freelance' LIMIT 1;
    SELECT id INTO v_cat_invest_id FROM public.categories WHERE user_id = v_user_id AND name = 'Investments' LIMIT 1;
    SELECT id INTO v_cat_food_id FROM public.categories WHERE user_id = v_user_id AND name = 'Food' LIMIT 1;
    SELECT id INTO v_cat_rent_id FROM public.categories WHERE user_id = v_user_id AND name = 'Rent' LIMIT 1;
    SELECT id INTO v_cat_shop_id FROM public.categories WHERE user_id = v_user_id AND name = 'Shopping' LIMIT 1;
    SELECT id INTO v_cat_travel_id FROM public.categories WHERE user_id = v_user_id AND name = 'Travel' LIMIT 1;
    SELECT id INTO v_cat_bills_id FROM public.categories WHERE user_id = v_user_id AND name = 'Bills' LIMIT 1;
    SELECT id INTO v_cat_ent_id FROM public.categories WHERE user_id = v_user_id AND name = 'Entertainment' LIMIT 1;

    -- 5. Delete any existing transactions/budgets/goals to avoid duplicated data
    DELETE FROM public.transactions WHERE user_id = v_user_id;
    DELETE FROM public.budgets WHERE user_id = v_user_id;
    DELETE FROM public.goals WHERE user_id = v_user_id;
    DELETE FROM public.notifications WHERE user_id = v_user_id;

    -- 6. Insert Mock Transactions (Income & Expenses over the last 30 days)
    -- Base Salary
    INSERT INTO public.transactions (user_id, category_id, amount, type, date, notes, payment_method)
    VALUES (v_user_id, v_cat_salary_id, 5000.00, 'income', NOW() - INTERVAL '20 days', 'Monthly Base Salary', 'Bank Transfer');
    
    -- Freelance Design Work
    INSERT INTO public.transactions (user_id, category_id, amount, type, date, notes, payment_method)
    VALUES (v_user_id, v_cat_freelance_id, 1200.00, 'income', NOW() - INTERVAL '12 days', 'Mobile UI Design Project', 'UPI');
    
    -- Investment Dividend
    INSERT INTO public.transactions (user_id, category_id, amount, type, date, notes, payment_method)
    VALUES (v_user_id, v_cat_invest_id, 350.00, 'income', NOW() - INTERVAL '4 days', 'Stock Portfolio Dividends', 'Bank Transfer');
    
    -- Rent
    INSERT INTO public.transactions (user_id, category_id, amount, type, date, notes, payment_method)
    VALUES (v_user_id, v_cat_rent_id, 1500.00, 'expense', NOW() - INTERVAL '19 days', 'Downtown Apartment Rent', 'Bank Transfer');
    
    -- Groceries
    INSERT INTO public.transactions (user_id, category_id, amount, type, date, notes, payment_method)
    VALUES (v_user_id, v_cat_food_id, 125.50, 'expense', NOW() - INTERVAL '5 days', 'Weekly Grocery Shopping', 'Card');
    
    -- Movie Night
    INSERT INTO public.transactions (user_id, category_id, amount, type, date, notes, payment_method)
    VALUES (v_user_id, v_cat_ent_id, 50.00, 'expense', NOW() - INTERVAL '2 days', 'Movie night with friends', 'Cash');
    
    -- Shopping
    INSERT INTO public.transactions (user_id, category_id, amount, type, date, notes, payment_method)
    VALUES (v_user_id, v_cat_shop_id, 349.99, 'expense', NOW() - INTERVAL '1 day', 'Noise-Cancelling Headphones', 'Card');
    
    -- Pizzeria
    INSERT INTO public.transactions (user_id, category_id, amount, type, date, notes, payment_method)
    VALUES (v_user_id, v_cat_food_id, 45.00, 'expense', NOW(), 'Dinner at Pizzeria', 'UPI');
    
    -- Flight Ticket
    INSERT INTO public.transactions (user_id, category_id, amount, type, date, notes, payment_method)
    VALUES (v_user_id, v_cat_travel_id, 280.00, 'expense', NOW() - INTERVAL '10 days', 'Weekend Trip Flight', 'Card');

    -- Broadband Bill
    INSERT INTO public.transactions (user_id, category_id, amount, type, date, notes, payment_method)
    VALUES (v_user_id, v_cat_bills_id, 80.00, 'expense', NOW() - INTERVAL '7 days', 'High-Speed Broadband Bill', 'UPI');

    -- 7. Insert Mock Budgets
    -- Food Budget: $500.00
    INSERT INTO public.budgets (user_id, category_id, amount, period, start_date, end_date)
    VALUES (v_user_id, v_cat_food_id, 500.00, 'monthly', CURRENT_DATE - INTERVAL '15 days', CURRENT_DATE + INTERVAL '15 days');
    
    -- Shopping Budget: $800.00
    INSERT INTO public.budgets (user_id, category_id, amount, period, start_date, end_date)
    VALUES (v_user_id, v_cat_shop_id, 800.00, 'monthly', CURRENT_DATE - INTERVAL '15 days', CURRENT_DATE + INTERVAL '15 days');

    -- 8. Insert Mock Goals
    -- Electric Superbike: $15000.00 target, $4500.00 saved
    INSERT INTO public.goals (user_id, name, target_amount, current_amount, deadline, status)
    VALUES (v_user_id, 'Electric Superbike', 15000.00, 4500.00, CURRENT_DATE + INTERVAL '180 days', 'active');
    
    -- Euro-Trip: $5000.00 target, $3200.00 saved
    INSERT INTO public.goals (user_id, name, target_amount, current_amount, deadline, status)
    VALUES (v_user_id, 'Euro-Trip Summer 2026', 5000.00, 3200.00, CURRENT_DATE + INTERVAL '90 days', 'active');

    -- 9. Insert Mock Notifications
    INSERT INTO public.notifications (user_id, title, message, type, is_read, created_at)
    VALUES (v_user_id, 'Budget Alert (Food)', 'You have used 34% of your food budget this month.', 'budget_alert', false, NOW() - INTERVAL '4 hours');
    
    INSERT INTO public.notifications (user_id, title, message, type, is_read, created_at)
    VALUES (v_user_id, 'Goal Milestone Achieved!', 'Your Euro-trip savings just crossed the 60% mark. Keep it up!', 'goal_reminder', true, NOW() - INTERVAL '3 days');

END $$;
