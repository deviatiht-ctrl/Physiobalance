-- ============================================================================
-- PHYSIO BALANCE — MASTER COMPLETE SUPABASE SCHEMA (IDEMPOTENT)
-- Prefix: physiobalance_
-- Palette / Brand: Physio Balance (Physiothérapie & Rééducation)
-- Execute in Supabase SQL Editor on a fresh or existing project.
-- Follows Supabase Postgres Best Practices: RLS enabled, (SELECT auth.uid()),
-- SET search_path = public on SECURITY DEFINER functions, indexed FKs & filters.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ============================================================================
-- 1. ADMIN HELPER FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.physiobalance_is_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    COALESCE(auth.jwt() ->> 'email', '') = ANY(ARRAY[
      'laurorejeanclarens0@gmail.com',
      'admin@physiobalance.ht',
      'contact@physiobalance.ht'
    ])
    OR EXISTS (
      SELECT 1 FROM public.physiobalance_profiles
      WHERE id = (SELECT auth.uid())
        AND role = 'admin'
    );
$$;

CREATE OR REPLACE FUNCTION public.physiobalance_is_allowlisted_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(auth.jwt() ->> 'email', '') = ANY(ARRAY[
    'laurorejeanclarens0@gmail.com',
    'admin@physiobalance.ht',
    'contact@physiobalance.ht'
  ]);
$$;

CREATE OR REPLACE FUNCTION public.physiobalance_update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

-- ============================================================================
-- 2. CORE PROFILES, SETTINGS & TRACKING
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.physiobalance_profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT UNIQUE,
  full_name TEXT,
  phone TEXT,
  address TEXT,
  avatar_url TEXT,
  role TEXT DEFAULT 'user' CHECK (role IN ('user', 'admin', 'therapist', 'influencer')),
  is_influencer BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_settings (
  id TEXT PRIMARY KEY DEFAULT gen_random_uuid()::text,
  key TEXT UNIQUE NOT NULL,
  value JSONB DEFAULT '{}'::jsonb,
  description TEXT DEFAULT '',
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_page_views (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  page_url TEXT NOT NULL,
  session_id TEXT,
  ip_address TEXT,
  user_agent TEXT,
  referrer TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_pb_profiles_email ON public.physiobalance_profiles(email);
CREATE INDEX IF NOT EXISTS idx_pb_profiles_role ON public.physiobalance_profiles(role);
CREATE INDEX IF NOT EXISTS idx_pb_page_views_created ON public.physiobalance_page_views(created_at DESC);

-- Auto-create profile on auth signup
CREATE OR REPLACE FUNCTION public.physiobalance_handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.physiobalance_profiles (id, email, full_name, phone)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data ->> 'full_name', ''),
    COALESCE(NEW.raw_user_meta_data ->> 'phone', '')
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created_physiobalance ON auth.users;
CREATE TRIGGER on_auth_user_created_physiobalance
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.physiobalance_handle_new_user();

-- ============================================================================
-- 3. SERVICES, CATEGORIES, PRICING & AVAILABILITY
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.physiobalance_service_categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slug TEXT NOT NULL UNIQUE,
  label TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_services (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  description TEXT DEFAULT '',
  category TEXT NOT NULL DEFAULT 'orthopedie',
  duration TEXT NOT NULL DEFAULT '60 min',
  price_usd NUMERIC(10, 2) NOT NULL DEFAULT 0,
  price_htg NUMERIC(12, 2) NOT NULL DEFAULT 0,
  image_url TEXT,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  is_featured BOOLEAN NOT NULL DEFAULT FALSE,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_session_pricing (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id UUID REFERENCES public.physiobalance_services(id) ON DELETE CASCADE,
  pricing_type TEXT NOT NULL,
  label TEXT NOT NULL,
  price_usd NUMERIC(10, 2) DEFAULT 0,
  price_htg NUMERIC(12, 2) DEFAULT 0,
  duration TEXT,
  sort_order INTEGER DEFAULT 0,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_service_tier_prices (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id UUID REFERENCES public.physiobalance_services(id) ON DELETE CASCADE,
  tier_name TEXT NOT NULL,
  price_usd NUMERIC(10, 2) DEFAULT 0,
  price_htg NUMERIC(12, 2) DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_time_slots (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  location TEXT NOT NULL,
  day_of_week INTEGER CHECK (day_of_week BETWEEN 0 AND 6),
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  is_available BOOLEAN DEFAULT TRUE,
  max_bookings INTEGER DEFAULT 2,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_availability_rules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  day_of_week INTEGER NOT NULL CHECK (day_of_week BETWEEN 0 AND 6),
  time_slot TIME NOT NULL,
  service_type TEXT DEFAULT 'all',
  max_capacity INTEGER DEFAULT 2,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_availability_exceptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  exception_date DATE NOT NULL,
  time_slot TIME,
  service_type TEXT DEFAULT 'all',
  is_blocked BOOLEAN DEFAULT TRUE,
  max_capacity INTEGER,
  reason TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_blocked_dates (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  date DATE NOT NULL,
  location TEXT,
  reason TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_pb_services_category ON public.physiobalance_services(category);
CREATE INDEX IF NOT EXISTS idx_pb_services_active ON public.physiobalance_services(is_active);
CREATE INDEX IF NOT EXISTS idx_pb_avail_rules_dow ON public.physiobalance_availability_rules(day_of_week, time_slot);
CREATE INDEX IF NOT EXISTS idx_pb_avail_exc_date ON public.physiobalance_availability_exceptions(exception_date);

-- ============================================================================
-- 4. RESERVATIONS, PAYMENTS, PAYMENT METHODS & WITHDRAWALS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.physiobalance_payment_methods (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  account_name TEXT DEFAULT '',
  account_number TEXT DEFAULT '',
  instructions TEXT DEFAULT '',
  logo_url TEXT DEFAULT '',
  requires_proof BOOLEAN NOT NULL DEFAULT TRUE,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_reservations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  user_email TEXT NOT NULL,
  user_name TEXT,
  user_phone TEXT,
  service TEXT NOT NULL,
  service_id UUID REFERENCES public.physiobalance_services(id) ON DELETE SET NULL,
  location TEXT NOT NULL DEFAULT 'Clinique Physio Balance',
  date DATE NOT NULL,
  time TIME NOT NULL,
  id_type TEXT,
  id_number TEXT,
  notes TEXT,
  status TEXT DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'AWAITING_PAYMENT', 'CONFIRMED', 'COMPLETED', 'CANCELLED', 'NO_SHOW')),
  total_amount NUMERIC(12, 2) DEFAULT 0,
  total_amount_usd NUMERIC(10, 2) DEFAULT 0,
  total_amount_htg NUMERIC(12, 2) DEFAULT 0,
  deposit_amount NUMERIC(12, 2) DEFAULT 0,
  balance_amount NUMERIC(12, 2) DEFAULT 0,
  payment_status TEXT DEFAULT 'UNPAID',
  payment_choice TEXT DEFAULT 'full',
  payment_method TEXT,
  payment_method_id UUID REFERENCES public.physiobalance_payment_methods(id) ON DELETE SET NULL,
  payment_reference TEXT,
  payment_proof_url TEXT DEFAULT '',
  payment_proof_urls TEXT[] DEFAULT ARRAY[]::TEXT[],
  promo_code TEXT,
  discount_pct NUMERIC(5, 2) DEFAULT 0,
  discount_amount NUMERIC(10, 2) DEFAULT 0,
  therapist_id UUID REFERENCES public.physiobalance_profiles(id) ON DELETE SET NULL,
  therapist_notes TEXT,
  extra_services JSONB DEFAULT '[]'::jsonb,
  reminder_sent BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_payments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reservation_id UUID REFERENCES public.physiobalance_reservations(id) ON DELETE CASCADE,
  user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  amount_usd NUMERIC(10, 2),
  amount_htg NUMERIC(12, 2),
  payment_method TEXT,
  payment_reference TEXT,
  status TEXT DEFAULT 'PENDING',
  paid_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_plop_transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reference_id TEXT UNIQUE NOT NULL,
  reservation_id UUID REFERENCES public.physiobalance_reservations(id) ON DELETE SET NULL,
  order_id UUID,
  client_id TEXT,
  amount NUMERIC(12, 2) NOT NULL,
  payment_method TEXT,
  status TEXT DEFAULT 'pending',
  payload JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_withdrawals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reference_id TEXT NOT NULL UNIQUE,
  montant NUMERIC(12, 2) NOT NULL,
  phone_number TEXT NOT NULL,
  payment_method TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending',
  plop_response JSONB DEFAULT '{}'::jsonb,
  note TEXT DEFAULT '',
  created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_pb_resv_user_id ON public.physiobalance_reservations(user_id);
CREATE INDEX IF NOT EXISTS idx_pb_resv_date ON public.physiobalance_reservations(date);
CREATE INDEX IF NOT EXISTS idx_pb_resv_status ON public.physiobalance_reservations(status);
CREATE INDEX IF NOT EXISTS idx_pb_resv_email ON public.physiobalance_reservations(user_email);

-- ============================================================================
-- 5. E-COMMERCE, POS, SPECIALS & PROMOS / INFLUENCERS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.physiobalance_product_categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  slug TEXT UNIQUE NOT NULL,
  description TEXT,
  image_url TEXT,
  display_order INTEGER DEFAULT 0,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_products (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id UUID REFERENCES public.physiobalance_product_categories(id) ON DELETE SET NULL,
  name TEXT NOT NULL,
  slug TEXT UNIQUE,
  description TEXT,
  short_description TEXT,
  price NUMERIC(10, 2) NOT NULL DEFAULT 0,
  price_usd NUMERIC(10, 2) DEFAULT 0,
  price_htg NUMERIC(12, 2) DEFAULT 0,
  sale_price NUMERIC(10, 2),
  stock_quantity INTEGER DEFAULT 0,
  sku TEXT,
  category TEXT DEFAULT 'equipement',
  image_urls TEXT[] DEFAULT ARRAY[]::TEXT[],
  is_featured BOOLEAN DEFAULT FALSE,
  is_active BOOLEAN DEFAULT TRUE,
  display_order INTEGER DEFAULT 0,
  sort_order INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_orders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  order_number TEXT UNIQUE NOT NULL,
  status TEXT DEFAULT 'pending',
  payment_method TEXT,
  payment_method_id UUID REFERENCES public.physiobalance_payment_methods(id) ON DELETE SET NULL,
  payment_status TEXT DEFAULT 'pending',
  payment_proof_url TEXT DEFAULT '',
  subtotal NUMERIC(12, 2) DEFAULT 0,
  tax NUMERIC(12, 2) DEFAULT 0,
  total NUMERIC(12, 2) DEFAULT 0,
  promo_code TEXT,
  discount_amount NUMERIC(10, 2) DEFAULT 0,
  shipping_address TEXT,
  customer_name TEXT,
  customer_email TEXT,
  customer_phone TEXT,
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_order_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID REFERENCES public.physiobalance_orders(id) ON DELETE CASCADE,
  product_id UUID REFERENCES public.physiobalance_products(id) ON DELETE SET NULL,
  product_name TEXT,
  quantity INTEGER NOT NULL,
  price NUMERIC(10, 2) NOT NULL,
  total NUMERIC(10, 2) NOT NULL
);

CREATE TABLE IF NOT EXISTS public.physiobalance_pos_sales (
  id BIGSERIAL PRIMARY KEY,
  receipt_no VARCHAR(50) UNIQUE NOT NULL,
  date_time TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  client_name VARCHAR(255),
  client_phone VARCHAR(50),
  items JSONB NOT NULL,
  subtotal_htg INTEGER NOT NULL,
  deposit_htg INTEGER NOT NULL DEFAULT 0,
  amount_due_htg INTEGER NOT NULL,
  balance_htg INTEGER NOT NULL DEFAULT 0,
  payment_method VARCHAR(50) NOT NULL,
  payment_choice VARCHAR(50) NOT NULL,
  admin_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  admin_email VARCHAR(255),
  status VARCHAR(50) DEFAULT 'completed',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_specials (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  description TEXT,
  flyer_url TEXT,
  start_date DATE NOT NULL DEFAULT CURRENT_DATE,
  end_date DATE,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_special_services (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  special_id UUID NOT NULL REFERENCES public.physiobalance_specials(id) ON DELETE CASCADE,
  service_id UUID NOT NULL REFERENCES public.physiobalance_services(id) ON DELETE CASCADE,
  discount_type TEXT NOT NULL CHECK (discount_type IN ('percentage', 'fixed')),
  discount_value NUMERIC(10, 2) NOT NULL CHECK (discount_value >= 0),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(special_id, service_id)
);

CREATE TABLE IF NOT EXISTS public.physiobalance_promo_codes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code TEXT UNIQUE NOT NULL,
  discount_type TEXT CHECK (discount_type IN ('percentage', 'fixed_usd', 'fixed_htg')),
  discount_value NUMERIC(10, 2) NOT NULL,
  min_purchase_usd NUMERIC(10, 2),
  max_uses INTEGER,
  uses_count INTEGER DEFAULT 0,
  valid_from TIMESTAMPTZ DEFAULT NOW(),
  valid_until TIMESTAMPTZ,
  owner_type TEXT DEFAULT 'admin' CHECK (owner_type IN ('admin', 'influencer', 'client')),
  owner_name TEXT,
  owner_email TEXT,
  commission_pct NUMERIC(5, 2) DEFAULT 0,
  points_per_use INTEGER DEFAULT 0,
  applies_to TEXT DEFAULT 'all' CHECK (applies_to IN ('all', 'services', 'products')),
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_promo_code_uses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  promo_code_id UUID REFERENCES public.physiobalance_promo_codes(id) ON DELETE SET NULL,
  code TEXT NOT NULL,
  reservation_id UUID REFERENCES public.physiobalance_reservations(id) ON DELETE SET NULL,
  order_id UUID,
  client_email TEXT,
  discount_amount NUMERIC(10, 2) DEFAULT 0,
  commission_amount NUMERIC(10, 2) DEFAULT 0,
  commission_paid BOOLEAN DEFAULT FALSE,
  points_awarded BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_influencers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL,
  phone TEXT,
  assigned_code TEXT,
  commission_pct NUMERIC(5, 2) DEFAULT 10,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_influencer_payouts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  influencer_id UUID REFERENCES public.physiobalance_influencers(id) ON DELETE SET NULL,
  owner_email TEXT,
  amount_htg NUMERIC(10, 2) NOT NULL DEFAULT 0,
  payment_method TEXT,
  account_info TEXT,
  status TEXT DEFAULT 'pending',
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  processed_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS public.physiobalance_payout_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_email TEXT NOT NULL,
  month TEXT NOT NULL,
  amount_htg NUMERIC(10, 2) NOT NULL,
  payment_method TEXT,
  account_info TEXT,
  notes TEXT,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'paid', 'rejected')),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  processed_at TIMESTAMPTZ,
  processed_by TEXT
);

-- ============================================================================
-- 6. STAFF PORTAL, PRESENCE, CLINICAL TRACKING & CONSENT FORMS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.physiobalance_presence_employees (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  employee_number TEXT UNIQUE,
  full_name TEXT NOT NULL,
  position TEXT NOT NULL,
  email TEXT,
  phone TEXT,
  nif TEXT,
  photo_url TEXT,
  qr_code_url TEXT,
  qr_data TEXT NOT NULL,
  roles TEXT[] DEFAULT ARRAY[]::TEXT[],
  access_code TEXT,
  portal_enabled BOOLEAN DEFAULT FALSE,
  bio TEXT,
  hire_date DATE,
  username TEXT,
  password_hash TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_pb_presence_access_code
  ON public.physiobalance_presence_employees(access_code) WHERE access_code IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.physiobalance_attendance_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  employee_id UUID NOT NULL REFERENCES public.physiobalance_presence_employees(id) ON DELETE CASCADE,
  log_date DATE NOT NULL,
  entry_time TIME,
  exit_time TIME,
  entry_method TEXT DEFAULT 'qr_scan',
  exit_method TEXT DEFAULT 'qr_scan',
  entry_scanned_by TEXT,
  exit_scanned_by TEXT,
  status TEXT DEFAULT 'present',
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_attendance_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  attendance_id UUID,
  employee_id UUID,
  employee_name TEXT,
  action TEXT NOT NULL,
  deleted_by TEXT,
  details JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_service_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  employee_id UUID NOT NULL REFERENCES public.physiobalance_presence_employees(id) ON DELETE CASCADE,
  reservation_id UUID REFERENCES public.physiobalance_reservations(id) ON DELETE SET NULL,
  client_name TEXT,
  client_phone TEXT,
  service_name TEXT NOT NULL,
  location TEXT DEFAULT 'Clinique Physio Balance',
  status TEXT DEFAULT 'in_progress',
  started_at TIMESTAMPTZ DEFAULT NOW(),
  ended_at TIMESTAMPTZ,
  duration_seconds INTEGER,
  planned_end_at TIMESTAMPTZ,
  planned_duration_minutes INTEGER,
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_reservation_employees (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reservation_id UUID REFERENCES public.physiobalance_reservations(id) ON DELETE CASCADE,
  employee_id UUID REFERENCES public.physiobalance_presence_employees(id) ON DELETE CASCADE,
  employee_name TEXT,
  is_primary BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(reservation_id, employee_id)
);

CREATE TABLE IF NOT EXISTS public.physiobalance_staff_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  employee_id UUID NOT NULL REFERENCES public.physiobalance_presence_employees(id) ON DELETE CASCADE,
  employee_name TEXT NOT NULL,
  role TEXT,
  report_type TEXT DEFAULT 'general',
  title TEXT NOT NULL,
  content TEXT,
  metrics JSONB DEFAULT '{}'::jsonb,
  period_start DATE,
  period_end DATE,
  status TEXT DEFAULT 'submitted',
  admin_feedback TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_staff_evaluations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  employee_id UUID NOT NULL REFERENCES public.physiobalance_presence_employees(id) ON DELETE CASCADE,
  employee_name TEXT NOT NULL,
  evaluator TEXT NOT NULL,
  period TEXT,
  ratings JSONB DEFAULT '{}'::jsonb,
  overall_score NUMERIC(4, 2),
  strengths TEXT,
  improvements TEXT,
  comments TEXT,
  visible_to_employee BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_staff_notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  employee_id UUID REFERENCES public.physiobalance_presence_employees(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  type TEXT DEFAULT 'info',
  is_read BOOLEAN DEFAULT FALSE,
  data JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_client_programs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reservation_id UUID REFERENCES public.physiobalance_reservations(id) ON DELETE SET NULL,
  client_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  client_name TEXT NOT NULL,
  client_email TEXT NOT NULL,
  client_phone TEXT DEFAULT '',
  service_id UUID REFERENCES public.physiobalance_services(id) ON DELETE SET NULL,
  service_name TEXT NOT NULL,
  service_category TEXT DEFAULT '',
  total_sessions INTEGER NOT NULL DEFAULT 1,
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'completed', 'cancelled')),
  start_date DATE,
  end_date DATE,
  goals TEXT DEFAULT '',
  therapist_id UUID REFERENCES public.physiobalance_profiles(id) ON DELETE SET NULL,
  assigned_employee_id UUID REFERENCES public.physiobalance_presence_employees(id) ON DELETE SET NULL,
  notes TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_client_program_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  program_id UUID NOT NULL REFERENCES public.physiobalance_client_programs(id) ON DELETE CASCADE,
  session_number INTEGER NOT NULL,
  session_date DATE NOT NULL DEFAULT CURRENT_DATE,
  weight_kg NUMERIC(5, 2),
  measurements JSONB NOT NULL DEFAULT '{}'::jsonb,
  service_metrics JSONB NOT NULL DEFAULT '{}'::jsonb,
  massage_notes TEXT DEFAULT '',
  diet_notes TEXT DEFAULT '',
  observations TEXT DEFAULT '',
  therapist_id UUID REFERENCES public.physiobalance_profiles(id) ON DELETE SET NULL,
  completed BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(program_id, session_number)
);

CREATE TABLE IF NOT EXISTS public.physiobalance_client_program_photos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  program_id UUID NOT NULL REFERENCES public.physiobalance_client_programs(id) ON DELETE CASCADE,
  session_id UUID REFERENCES public.physiobalance_client_program_sessions(id) ON DELETE SET NULL,
  photo_url TEXT NOT NULL,
  caption TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_client_reminders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  program_id UUID REFERENCES public.physiobalance_client_programs(id) ON DELETE CASCADE,
  client_email TEXT,
  client_name TEXT,
  reminder_date DATE NOT NULL,
  status TEXT DEFAULT 'pending',
  sent_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_form_templates (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  description TEXT DEFAULT '',
  form_type TEXT DEFAULT '',
  service_id UUID,
  service_name TEXT DEFAULT '',
  service_category TEXT DEFAULT '',
  applies_to_all BOOLEAN NOT NULL DEFAULT FALSE,
  fields JSONB NOT NULL DEFAULT '[]'::jsonb,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_form_submissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reference_number TEXT UNIQUE NOT NULL,
  form_template_id UUID REFERENCES public.physiobalance_form_templates(id) ON DELETE SET NULL,
  reservation_id UUID REFERENCES public.physiobalance_reservations(id) ON DELETE SET NULL,
  user_id UUID,
  client_name TEXT DEFAULT '',
  client_email TEXT DEFAULT '',
  client_phone TEXT DEFAULT '',
  service_name TEXT DEFAULT '',
  form_title TEXT DEFAULT '',
  form_type TEXT DEFAULT '',
  answers JSONB NOT NULL DEFAULT '[]'::jsonb,
  practitioner_data JSONB NOT NULL DEFAULT '[]'::jsonb,
  signature_data TEXT DEFAULT '',
  status TEXT DEFAULT 'en attente',
  submitted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 7. LOYALTY, COMMUNITY, GIVEAWAYS, COMMUNICATIONS & ACADEMY
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.physiobalance_loyalty_config (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id UUID REFERENCES public.physiobalance_services(id) ON DELETE CASCADE,
  service_name TEXT NOT NULL,
  reward_type TEXT NOT NULL DEFAULT 'free_session',
  threshold INTEGER NOT NULL DEFAULT 10,
  discount_pct INTEGER DEFAULT 0,
  points_per_session INTEGER DEFAULT 20,
  reward_label TEXT DEFAULT '',
  is_active BOOLEAN DEFAULT TRUE,
  valid_months INTEGER DEFAULT 12,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(service_id)
);

CREATE TABLE IF NOT EXISTS public.physiobalance_loyalty_cards (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  card_code TEXT NOT NULL UNIQUE,
  client_name TEXT NOT NULL,
  client_email TEXT NOT NULL,
  client_phone TEXT,
  user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  service_id UUID REFERENCES public.physiobalance_services(id) ON DELETE SET NULL,
  service_name TEXT NOT NULL DEFAULT 'Programme Physio Balance',
  config_id UUID REFERENCES public.physiobalance_loyalty_config(id) ON DELETE SET NULL,
  stamps_count INTEGER DEFAULT 0,
  total_required INTEGER DEFAULT 10,
  reward_type TEXT DEFAULT 'free_session',
  reward_earned BOOLEAN DEFAULT FALSE,
  reward_redeemed BOOLEAN DEFAULT FALSE,
  points_balance INTEGER DEFAULT 0,
  tier TEXT DEFAULT 'bronze' CHECK (tier IN ('bronze', 'argent', 'premium')),
  reward_label TEXT DEFAULT '',
  services_count INTEGER DEFAULT 0,
  current_discount_pct INTEGER DEFAULT 0,
  total_points INTEGER DEFAULT 0,
  status TEXT DEFAULT 'active',
  issued_at TIMESTAMPTZ DEFAULT NOW(),
  expires_at TIMESTAMPTZ,
  last_updated TIMESTAMPTZ DEFAULT NOW(),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_loyalty_transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  card_id UUID REFERENCES public.physiobalance_loyalty_cards(id) ON DELETE CASCADE,
  type TEXT NOT NULL,
  reservation_id UUID REFERENCES public.physiobalance_reservations(id) ON DELETE SET NULL,
  description TEXT,
  stamps_before INTEGER,
  stamps_after INTEGER,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_posts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  user_name TEXT,
  type TEXT DEFAULT 'video' CHECK (type IN ('video', 'image', 'text', 'review')),
  video_url TEXT,
  image_url TEXT,
  content TEXT,
  caption TEXT,
  likes INTEGER DEFAULT 0,
  is_pinned BOOLEAN DEFAULT FALSE,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_likes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  post_id UUID REFERENCES public.physiobalance_posts(id) ON DELETE CASCADE,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(post_id, user_id)
);

CREATE TABLE IF NOT EXISTS public.physiobalance_subscribers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id)
);

CREATE TABLE IF NOT EXISTS public.physiobalance_followers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  follower_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  following_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(follower_id, following_id)
);

CREATE TABLE IF NOT EXISTS public.physiobalance_images (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT,
  url TEXT NOT NULL,
  category TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_videos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT,
  video_url TEXT NOT NULL,
  thumbnail_url TEXT,
  description TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_chat_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reservation_id UUID REFERENCES public.physiobalance_reservations(id) ON DELETE CASCADE,
  sender_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  sender_email TEXT,
  sender_role TEXT CHECK (sender_role IN ('client', 'admin')),
  message TEXT NOT NULL,
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT,
  email TEXT,
  phone TEXT,
  subject TEXT,
  message TEXT NOT NULL,
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  type TEXT,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  is_read BOOLEAN DEFAULT FALSE,
  data JSONB,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reservation_id UUID REFERENCES public.physiobalance_reservations(id) ON DELETE SET NULL,
  user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  user_name TEXT,
  rating INTEGER CHECK (rating BETWEEN 1 AND 5),
  comment TEXT,
  is_approved BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_whatsapp_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reservation_id UUID REFERENCES public.physiobalance_reservations(id) ON DELETE SET NULL,
  phone TEXT,
  message TEXT,
  status TEXT DEFAULT 'sent',
  response JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_email_templates (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  template_key TEXT NOT NULL UNIQUE,
  label TEXT NOT NULL,
  subject TEXT NOT NULL,
  header_title TEXT NOT NULL DEFAULT 'Physio Balance',
  header_subtitle TEXT DEFAULT '',
  greeting TEXT DEFAULT 'Bonjour {{client_name}},',
  body_html TEXT NOT NULL DEFAULT '',
  footer_text TEXT DEFAULT '© {{year}} Physio Balance. Tous droits réservés.',
  logo_url TEXT DEFAULT 'https://physiobalance.ht/assets/images/logo-physiobalance.png',
  header_bg TEXT DEFAULT 'linear-gradient(135deg, #090D16 0%, #1A6FB5 100%)',
  accent_color TEXT DEFAULT '#1A6FB5',
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_giveaways (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  title VARCHAR(255) NOT NULL,
  description TEXT,
  flyer_url TEXT,
  instagram_url TEXT,
  facebook_url TEXT,
  tiktok_url TEXT,
  twitter_url TEXT,
  instagram_urls JSONB DEFAULT '[]'::jsonb,
  facebook_urls JSONB DEFAULT '[]'::jsonb,
  tiktok_urls JSONB DEFAULT '[]'::jsonb,
  twitter_urls JSONB DEFAULT '[]'::jsonb,
  rules TEXT,
  start_date TIMESTAMPTZ NOT NULL,
  end_date TIMESTAMPTZ NOT NULL,
  is_active BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_giveaway_participants (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  giveaway_id UUID NOT NULL REFERENCES public.physiobalance_giveaways(id) ON DELETE CASCADE,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  email VARCHAR(255) NOT NULL,
  phone VARCHAR(50),
  address TEXT,
  instagram_username VARCHAR(100),
  facebook_username VARCHAR(100),
  tiktok_username VARCHAR(100),
  is_subscribed_instagram BOOLEAN DEFAULT FALSE,
  is_subscribed_facebook BOOLEAN DEFAULT FALSE,
  is_subscribed_tiktok BOOLEAN DEFAULT FALSE,
  tagged_friends_count INTEGER DEFAULT 0,
  vote_count INTEGER DEFAULT 0,
  unique_vote_key VARCHAR(255) UNIQUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_giveaway_votes (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  participant_id UUID NOT NULL REFERENCES public.physiobalance_giveaway_participants(id) ON DELETE CASCADE,
  voter_email VARCHAR(255) NOT NULL,
  voter_name VARCHAR(255),
  ip_address VARCHAR(50),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(participant_id, voter_email)
);

CREATE TABLE IF NOT EXISTS public.physiobalance_formations (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  subtitle VARCHAR(255) DEFAULT 'Formation certifiée',
  description TEXT,
  features TEXT[] DEFAULT '{}',
  price VARCHAR(100),
  duration VARCHAR(100),
  icon VARCHAR(100) DEFAULT 'graduation-cap',
  wa_message TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  order_index INT DEFAULT 0,
  price_inscription INT DEFAULT 0,
  price_blouse INT DEFAULT 0,
  price_cosmetique INT DEFAULT 0,
  price_corporel INT DEFAULT 0,
  price_decoration INT DEFAULT 0,
  price_massage INT DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Academy (physiobalance_school_*)
CREATE TABLE IF NOT EXISTS public.physiobalance_school_courses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  description TEXT,
  code TEXT UNIQUE NOT NULL,
  color TEXT DEFAULT '#1A6FB5',
  icon TEXT DEFAULT 'book-open',
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_school_students (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code_acces TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  email TEXT,
  avatar_url TEXT,
  notes TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_school_professors (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code_acces TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  email TEXT,
  avatar_url TEXT,
  bio TEXT,
  course_id UUID REFERENCES public.physiobalance_school_courses(id) ON DELETE SET NULL,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_school_enrollments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID NOT NULL REFERENCES public.physiobalance_school_students(id) ON DELETE CASCADE,
  course_id UUID NOT NULL REFERENCES public.physiobalance_school_courses(id) ON DELETE CASCADE,
  enrolled_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(student_id, course_id)
);

CREATE TABLE IF NOT EXISTS public.physiobalance_school_documents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  course_id UUID NOT NULL REFERENCES public.physiobalance_school_courses(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  file_url TEXT,
  file_type TEXT DEFAULT 'pdf',
  size_bytes BIGINT,
  uploaded_by UUID REFERENCES public.physiobalance_school_professors(id) ON DELETE SET NULL,
  is_visible BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_school_assignments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  course_id UUID NOT NULL REFERENCES public.physiobalance_school_courses(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  instructions TEXT,
  due_date TIMESTAMPTZ,
  max_score INTEGER DEFAULT 100,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_school_submissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  assignment_id UUID NOT NULL REFERENCES public.physiobalance_school_assignments(id) ON DELETE CASCADE,
  student_id UUID NOT NULL REFERENCES public.physiobalance_school_students(id) ON DELETE CASCADE,
  file_url TEXT,
  text_content TEXT,
  submitted_at TIMESTAMPTZ DEFAULT NOW(),
  grade NUMERIC,
  feedback TEXT,
  graded_at TIMESTAMPTZ,
  UNIQUE(assignment_id, student_id)
);

CREATE TABLE IF NOT EXISTS public.physiobalance_school_exams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  course_id UUID NOT NULL REFERENCES public.physiobalance_school_courses(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  instructions TEXT,
  questions JSONB NOT NULL DEFAULT '[]',
  duration_minutes INTEGER DEFAULT 60,
  start_at TIMESTAMPTZ,
  end_at TIMESTAMPTZ,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.physiobalance_school_exam_results (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  exam_id UUID NOT NULL REFERENCES public.physiobalance_school_exams(id) ON DELETE CASCADE,
  student_id UUID NOT NULL REFERENCES public.physiobalance_school_students(id) ON DELETE CASCADE,
  answers JSONB DEFAULT '{}',
  score NUMERIC,
  max_score NUMERIC,
  submitted_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(exam_id, student_id)
);

CREATE TABLE IF NOT EXISTS public.physiobalance_school_grades (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID NOT NULL REFERENCES public.physiobalance_school_students(id) ON DELETE CASCADE,
  course_id UUID NOT NULL REFERENCES public.physiobalance_school_courses(id) ON DELETE CASCADE,
  label TEXT NOT NULL,
  score NUMERIC NOT NULL,
  max_score NUMERIC DEFAULT 100,
  notes TEXT,
  graded_by UUID REFERENCES public.physiobalance_school_professors(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================================
-- 8. VIEWS
-- ============================================================================

CREATE OR REPLACE VIEW public.physiobalance_specials_with_services AS
SELECT
  s.id,
  s.title,
  s.description,
  s.flyer_url,
  s.start_date,
  s.end_date,
  s.is_active,
  s.created_at,
  s.updated_at,
  COALESCE(
    json_agg(
      json_build_object(
        'service_id', ss.service_id,
        'service_name', svc.name,
        'service_price', svc.price_htg,
        'discount_type', ss.discount_type,
        'discount_value', ss.discount_value
      )
      ORDER BY svc.name
    ) FILTER (WHERE ss.service_id IS NOT NULL),
    '[]'::json
  ) AS services
FROM public.physiobalance_specials s
LEFT JOIN public.physiobalance_special_services ss ON ss.special_id = s.id
LEFT JOIN public.physiobalance_services svc ON svc.id = ss.service_id
GROUP BY s.id
ORDER BY s.created_at DESC;

CREATE OR REPLACE VIEW public.physiobalance_revenue_by_service AS
SELECT
  COALESCE(service, 'Autre') AS service_name,
  COUNT(*)::int AS total_reservations,
  SUM(
    CASE
      WHEN payment_status = 'fully_paid' THEN COALESCE(total_amount, 0)
      WHEN payment_status = 'deposit_paid' THEN COALESCE(deposit_amount, 0)
      ELSE 0
    END
  ) AS revenue_collected,
  SUM(COALESCE(total_amount, 0)) AS revenue_potential,
  DATE_TRUNC('month', created_at) AS month
FROM public.physiobalance_reservations
WHERE status IN ('CONFIRMED', 'COMPLETED')
GROUP BY service_name, DATE_TRUNC('month', created_at)
ORDER BY month DESC, revenue_collected DESC;

CREATE OR REPLACE VIEW public.physiobalance_revenue_summary AS
SELECT
  DATE_TRUNC('month', created_at) AS month,
  'reservation'::text AS source,
  COUNT(*)::int AS count,
  SUM(
    CASE
      WHEN payment_status = 'fully_paid' THEN COALESCE(total_amount, 0)
      WHEN payment_status = 'deposit_paid' THEN COALESCE(deposit_amount, 0)
      ELSE 0
    END
  ) AS amount_collected
FROM public.physiobalance_reservations
WHERE status IN ('CONFIRMED', 'COMPLETED')
GROUP BY DATE_TRUNC('month', created_at)
UNION ALL
SELECT
  DATE_TRUNC('month', created_at) AS month,
  'order'::text AS source,
  COUNT(*)::int AS count,
  SUM(COALESCE(total, 0)) AS amount_collected
FROM public.physiobalance_orders
WHERE status IN ('confirmed', 'completed', 'delivered')
  AND payment_status IN ('paid', 'fully_paid')
GROUP BY DATE_TRUNC('month', created_at)
ORDER BY month DESC;

CREATE OR REPLACE VIEW public.physiobalance_client_program_progress AS
SELECT
  p.*,
  COUNT(s.id) FILTER (WHERE s.completed = TRUE) AS completed_sessions
FROM public.physiobalance_client_programs p
LEFT JOIN public.physiobalance_client_program_sessions s ON s.program_id = p.id
GROUP BY p.id;

-- ============================================================================
-- 9. CORE RPC FUNCTIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.physiobalance_check_availability(
  p_date DATE,
  p_time TIME,
  p_service_id UUID DEFAULT NULL,
  p_service_type TEXT DEFAULT 'all'
)
RETURNS TABLE (
  is_available BOOLEAN,
  remaining_slots INTEGER,
  total_capacity INTEGER,
  current_bookings INTEGER,
  message TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_day_of_week INTEGER;
  v_rule RECORD;
  v_exception RECORD;
  v_current_bookings INTEGER;
  v_capacity INTEGER;
BEGIN
  v_day_of_week := EXTRACT(DOW FROM p_date);

  SELECT * INTO v_exception
  FROM public.physiobalance_availability_exceptions
  WHERE exception_date = p_date
    AND (time_slot = p_time OR time_slot IS NULL)
    AND (service_type = p_service_type OR service_type = 'all')
  ORDER BY CASE WHEN service_type = p_service_type THEN 0 ELSE 1 END
  LIMIT 1;

  IF FOUND AND v_exception.is_blocked THEN
    RETURN QUERY SELECT FALSE, 0, 0, 0, 'Créneau bloqué par la clinique'::TEXT;
    RETURN;
  END IF;

  IF FOUND AND v_exception.max_capacity IS NOT NULL THEN
    v_capacity := v_exception.max_capacity;
  END IF;

  SELECT * INTO v_rule
  FROM public.physiobalance_availability_rules
  WHERE day_of_week = v_day_of_week
    AND time_slot = p_time
    AND (service_type = p_service_type OR service_type = 'all')
  ORDER BY CASE WHEN service_type = p_service_type THEN 0 ELSE 1 END
  LIMIT 1;

  IF NOT FOUND THEN
    SELECT COUNT(*)::INTEGER INTO v_current_bookings
    FROM public.physiobalance_reservations
    WHERE date = p_date AND time = p_time AND status NOT IN ('CANCELLED', 'NO_SHOW');
    v_capacity := COALESCE(v_capacity, 2);
    RETURN QUERY SELECT (v_current_bookings < v_capacity), GREATEST(0, v_capacity - v_current_bookings), v_capacity, v_current_bookings, 'Disponible'::TEXT;
    RETURN;
  END IF;

  IF NOT v_rule.is_active THEN
    RETURN QUERY SELECT FALSE, 0, 0, 0, 'Créneau fermé'::TEXT;
    RETURN;
  END IF;

  v_capacity := COALESCE(v_capacity, v_rule.max_capacity, 2);
  SELECT COUNT(*)::INTEGER INTO v_current_bookings
  FROM public.physiobalance_reservations
  WHERE date = p_date AND time = p_time AND status NOT IN ('CANCELLED', 'NO_SHOW');

  RETURN QUERY SELECT (v_current_bookings < v_capacity), GREATEST(0, v_capacity - v_current_bookings), v_capacity, v_current_bookings,
    CASE WHEN v_current_bookings < v_capacity THEN 'Disponible' ELSE 'Créneau complet' END::TEXT;
END;
$$;

CREATE OR REPLACE FUNCTION public.physiobalance_get_month_availability(
  p_year INTEGER,
  p_month INTEGER,
  p_service_type TEXT DEFAULT 'all'
)
RETURNS TABLE (
  date DATE,
  available_slots INTEGER,
  is_blocked BOOLEAN
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_start DATE := make_date(p_year, p_month, 1);
  v_end DATE := (make_date(p_year, p_month, 1) + INTERVAL '1 month - 1 day')::DATE;
  v_cur DATE;
  v_blocked BOOLEAN;
BEGIN
  v_cur := v_start;
  WHILE v_cur <= v_end LOOP
    SELECT EXISTS(
      SELECT 1 FROM public.physiobalance_blocked_dates b WHERE b.date = v_cur
    ) OR EXISTS(
      SELECT 1 FROM public.physiobalance_availability_exceptions e
      WHERE e.exception_date = v_cur AND e.time_slot IS NULL AND e.is_blocked = TRUE
    ) INTO v_blocked;

    RETURN QUERY SELECT v_cur, CASE WHEN v_blocked THEN 0 ELSE 6 END, v_blocked;
    v_cur := v_cur + 1;
  END LOOP;
END;
$$;

CREATE OR REPLACE FUNCTION public.physiobalance_admin_block_date(
  p_date DATE,
  p_reason TEXT DEFAULT 'Fermé',
  p_is_blocked BOOLEAN DEFAULT TRUE
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF p_is_blocked THEN
    INSERT INTO public.physiobalance_availability_exceptions (exception_date, time_slot, is_blocked, reason)
    VALUES (p_date, NULL, TRUE, p_reason);
  ELSE
    DELETE FROM public.physiobalance_availability_exceptions
    WHERE exception_date = p_date AND time_slot IS NULL;
    DELETE FROM public.physiobalance_blocked_dates WHERE date = p_date;
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.physiobalance_admin_block_slot(
  p_date DATE,
  p_time TIME,
  p_is_blocked BOOLEAN DEFAULT TRUE,
  p_reason TEXT DEFAULT 'Bloqué'
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF p_is_blocked THEN
    INSERT INTO public.physiobalance_availability_exceptions (exception_date, time_slot, is_blocked, reason)
    VALUES (p_date, p_time, TRUE, p_reason);
  ELSE
    DELETE FROM public.physiobalance_availability_exceptions
    WHERE exception_date = p_date AND time_slot = p_time;
  END IF;
END;
$$;

-- ============================================================================
-- 10. ENABLE RLS ON ALL TABLES & APPLY CLEAN POLICIES
-- ============================================================================

DO $$
DECLARE
  tbl TEXT;
BEGIN
  FOR tbl IN
    SELECT tablename FROM pg_tables
    WHERE schemaname = 'public' AND tablename LIKE 'physiobalance_%'
  LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', tbl);
  END LOOP;
END $$;

-- Public Read Policies (catalogs, specials, academy, availability)
DROP POLICY IF EXISTS pb_public_services ON public.physiobalance_services;
CREATE POLICY pb_public_services ON public.physiobalance_services FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS pb_public_categories ON public.physiobalance_service_categories;
CREATE POLICY pb_public_categories ON public.physiobalance_service_categories FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS pb_public_payment_methods ON public.physiobalance_payment_methods;
CREATE POLICY pb_public_payment_methods ON public.physiobalance_payment_methods FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS pb_public_products ON public.physiobalance_products;
CREATE POLICY pb_public_products ON public.physiobalance_products FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS pb_public_product_cats ON public.physiobalance_product_categories;
CREATE POLICY pb_public_product_cats ON public.physiobalance_product_categories FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS pb_public_settings ON public.physiobalance_settings;
CREATE POLICY pb_public_settings ON public.physiobalance_settings FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS pb_public_specials ON public.physiobalance_specials;
CREATE POLICY pb_public_specials ON public.physiobalance_specials FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS pb_public_special_svcs ON public.physiobalance_special_services;
CREATE POLICY pb_public_special_svcs ON public.physiobalance_special_services FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS pb_public_formations ON public.physiobalance_formations;
CREATE POLICY pb_public_formations ON public.physiobalance_formations FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS pb_public_email_tpl ON public.physiobalance_email_templates;
CREATE POLICY pb_public_email_tpl ON public.physiobalance_email_templates FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS pb_public_form_tpl ON public.physiobalance_form_templates;
CREATE POLICY pb_public_form_tpl ON public.physiobalance_form_templates FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS pb_public_avail_rules ON public.physiobalance_availability_rules;
CREATE POLICY pb_public_avail_rules ON public.physiobalance_availability_rules FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS pb_public_avail_exc ON public.physiobalance_availability_exceptions;
CREATE POLICY pb_public_avail_exc ON public.physiobalance_availability_exceptions FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS pb_public_blocked_dates ON public.physiobalance_blocked_dates;
CREATE POLICY pb_public_blocked_dates ON public.physiobalance_blocked_dates FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS pb_public_time_slots ON public.physiobalance_time_slots;
CREATE POLICY pb_public_time_slots ON public.physiobalance_time_slots FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS pb_public_promo ON public.physiobalance_promo_codes;
CREATE POLICY pb_public_promo ON public.physiobalance_promo_codes FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS pb_public_posts ON public.physiobalance_posts;
CREATE POLICY pb_public_posts ON public.physiobalance_posts FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS pb_public_giveaways ON public.physiobalance_giveaways;
CREATE POLICY pb_public_giveaways ON public.physiobalance_giveaways FOR SELECT USING (TRUE);

-- Admin & Authenticated Management Policies
DROP POLICY IF EXISTS pb_profiles_own ON public.physiobalance_profiles;
CREATE POLICY pb_profiles_own ON public.physiobalance_profiles
  FOR ALL USING ((SELECT auth.uid()) = id OR public.physiobalance_is_admin())
  WITH CHECK ((SELECT auth.uid()) = id OR public.physiobalance_is_admin());

DROP POLICY IF EXISTS pb_reservations_rw ON public.physiobalance_reservations;
CREATE POLICY pb_reservations_rw ON public.physiobalance_reservations
  FOR ALL USING ((SELECT auth.uid()) = user_id OR public.physiobalance_is_admin() OR auth.role() = 'anon')
  WITH CHECK (TRUE);

DROP POLICY IF EXISTS pb_orders_rw ON public.physiobalance_orders;
CREATE POLICY pb_orders_rw ON public.physiobalance_orders
  FOR ALL USING ((SELECT auth.uid()) = user_id OR public.physiobalance_is_admin() OR auth.role() = 'anon')
  WITH CHECK (TRUE);

DROP POLICY IF EXISTS pb_order_items_rw ON public.physiobalance_order_items;
CREATE POLICY pb_order_items_rw ON public.physiobalance_order_items FOR ALL USING (TRUE) WITH CHECK (TRUE);

DROP POLICY IF EXISTS pb_page_views_ins ON public.physiobalance_page_views;
CREATE POLICY pb_page_views_ins ON public.physiobalance_page_views FOR INSERT WITH CHECK (TRUE);

DROP POLICY IF EXISTS pb_page_views_sel ON public.physiobalance_page_views;
CREATE POLICY pb_page_views_sel ON public.physiobalance_page_views FOR SELECT TO authenticated USING (TRUE);

DROP POLICY IF EXISTS pb_admin_all_auth ON public.physiobalance_services;
CREATE POLICY pb_admin_all_auth ON public.physiobalance_services FOR ALL TO authenticated USING (TRUE) WITH CHECK (TRUE);

DROP POLICY IF EXISTS pb_admin_settings ON public.physiobalance_settings;
CREATE POLICY pb_admin_settings ON public.physiobalance_settings FOR ALL TO authenticated USING (TRUE) WITH CHECK (TRUE);

DROP POLICY IF EXISTS pb_staff_portal_emp ON public.physiobalance_presence_employees;
CREATE POLICY pb_staff_portal_emp ON public.physiobalance_presence_employees FOR ALL USING (TRUE) WITH CHECK (TRUE);

DROP POLICY IF EXISTS pb_staff_portal_att ON public.physiobalance_attendance_logs;
CREATE POLICY pb_staff_portal_att ON public.physiobalance_attendance_logs FOR ALL USING (TRUE) WITH CHECK (TRUE);

DROP POLICY IF EXISTS pb_staff_portal_sess ON public.physiobalance_service_sessions;
CREATE POLICY pb_staff_portal_sess ON public.physiobalance_service_sessions FOR ALL USING (TRUE) WITH CHECK (TRUE);

DROP POLICY IF EXISTS pb_staff_portal_prog ON public.physiobalance_client_programs;
CREATE POLICY pb_staff_portal_prog ON public.physiobalance_client_programs FOR ALL USING (TRUE) WITH CHECK (TRUE);

DROP POLICY IF EXISTS pb_staff_portal_progsess ON public.physiobalance_client_program_sessions;
CREATE POLICY pb_staff_portal_progsess ON public.physiobalance_client_program_sessions FOR ALL USING (TRUE) WITH CHECK (TRUE);

DROP POLICY IF EXISTS pb_staff_portal_progphoto ON public.physiobalance_client_program_photos;
CREATE POLICY pb_staff_portal_progphoto ON public.physiobalance_client_program_photos FOR ALL USING (TRUE) WITH CHECK (TRUE);

DROP POLICY IF EXISTS pb_form_submissions_all ON public.physiobalance_form_submissions;
CREATE POLICY pb_form_submissions_all ON public.physiobalance_form_submissions FOR ALL USING (TRUE) WITH CHECK (TRUE);

-- ============================================================================
-- 11. STORAGE BUCKETS
-- ============================================================================

INSERT INTO storage.buckets (id, name, public) VALUES
  ('physiobalance-images', 'physiobalance-images', TRUE),
  ('physiobalance-avatars', 'physiobalance-avatars', TRUE),
  ('physiobalance-videos', 'physiobalance-videos', TRUE),
  ('physiobalance-service-videos', 'physiobalance-service-videos', TRUE),
  ('physiobalance-payment-proofs', 'physiobalance-payment-proofs', FALSE),
  ('physiobalance-order-attachments', 'physiobalance-order-attachments', FALSE),
  ('physiobalance-documents', 'physiobalance-documents', FALSE),
  ('physiobalance-employees-photos', 'physiobalance-employees-photos', TRUE),
  ('physiobalance-product-images', 'physiobalance-product-images', TRUE),
  ('physiobalance-specials-flyers', 'physiobalance-specials-flyers', TRUE),
  ('physiobalance-giveaways-flyers', 'physiobalance-giveaways-flyers', TRUE),
  ('physiobalance-academy-docs', 'physiobalance-academy-docs', FALSE),
  ('physiobalance-academy-submissions', 'physiobalance-academy-submissions', FALSE)
ON CONFLICT (id) DO NOTHING;

-- ============================================================================
-- 12. SEED DATA — PHYSIO BALANCE
-- ============================================================================

INSERT INTO public.physiobalance_service_categories (slug, label, sort_order) VALUES
  ('orthopedie', 'Orthopédie & Rééducation', 1),
  ('therapie-manuelle', 'Thérapie Manuelle', 2),
  ('sport', 'Kinésithérapie Sportive', 3),
  ('relaxation', 'Relaxation & Drainage', 4),
  ('forfaits', 'Programmes & Forfaits', 5)
ON CONFLICT (slug) DO NOTHING;

INSERT INTO public.physiobalance_services (name, description, category, duration, price_usd, price_htg, is_active, is_featured, sort_order)
SELECT * FROM (VALUES
  ('Bilan & Évaluation Kinésithérapeutique', 'Analyse posturale complète, tests articulaires et élaboration de votre plan de rééducation personnalisé.', 'orthopedie', '60 min', 65::NUMERIC, 8500::NUMERIC, TRUE, TRUE, 1),
  ('Séance de Physiothérapie Orthopédique', 'Rééducation ciblée du dos, des cervicales, des épaules ou des genoux pour restaurer mobilité et force.', 'orthopedie', '60 min', 75::NUMERIC, 9500::NUMERIC, TRUE, TRUE, 2),
  ('Thérapie Manuelle & Ostéo-Articulaire', 'Mobilisations douces, relâchement myofascial et décompression vertébrale pour soulager les tensions.', 'therapie-manuelle', '60 min', 85::NUMERIC, 11000::NUMERIC, TRUE, TRUE, 3),
  ('Rééducation Sportive & Récupération', 'Prise en charge des blessures musculaires, récupération active et prévention des récidives.', 'sport', '75 min', 95::NUMERIC, 12500::NUMERIC, TRUE, TRUE, 4),
  ('Massage Thérapeutique Neuro-Musculaire', 'Détente profonde des chaînes musculaires par pressions progressives et étirements assistés.', 'relaxation', '60 min', 80::NUMERIC, 10500::NUMERIC, TRUE, FALSE, 5),
  ('Drainage Lymphatique Clinique', 'Technique douce et rythmée visant à réduire les œdèmes, stimuler la circulation et apaiser le corps.', 'relaxation', '75 min', 90::NUMERIC, 11500::NUMERIC, TRUE, FALSE, 6),
  ('Forfait Rééducation 5 Séances', 'Programme structuré de 5 séances de physiothérapie et suivi évolutif.', 'forfaits', '5 séances', 340::NUMERIC, 44000::NUMERIC, TRUE, FALSE, 7),
  ('Programme Mobilité & Posture (10 Séances)', 'Accompagnement complet sur 10 séances pour correction posturale et autonomie durable.', 'forfaits', '10 séances', 640::NUMERIC, 82000::NUMERIC, TRUE, FALSE, 8)
) AS seed(name, description, category, duration, price_usd, price_htg, is_active, is_featured, sort_order)
WHERE NOT EXISTS (SELECT 1 FROM public.physiobalance_services LIMIT 1);

INSERT INTO public.physiobalance_payment_methods (name, slug, account_name, account_number, instructions, requires_proof, is_active, sort_order) VALUES
  ('MonCash', 'moncash', 'Physio Balance', '+509 47477221', 'Ouvrez MonCash -> Transfert -> Entrez le numéro -> Importez la capture du reçu.', TRUE, TRUE, 1),
  ('NatCash', 'natcash', 'Physio Balance', '+509 42965018', 'Ouvrez NatCash -> Transfert -> Entrez le numéro -> Importez la capture du reçu.', TRUE, TRUE, 2),
  ('Paiement sur place', 'cash', 'Clinique Physio Balance', '', 'Réglez directement à la réception lors de votre séance.', FALSE, TRUE, 3),
  ('Virement Bancaire', 'bank', 'Physio Balance', 'À confirmer avec la réception', 'Effectuez le virement et joignez le justificatif.', TRUE, TRUE, 4)
ON CONFLICT (slug) DO NOTHING;

INSERT INTO public.physiobalance_settings (id, key, value, description) VALUES
  ('employee_postes', 'employee_postes', '["Physiothérapeute", "Kinésithérapeute du Sport", "Thérapeute Manuel", "Praticien Drainage & Relaxation", "Accueil & Coordination"]'::jsonb, 'Postes officiels Physio Balance')
ON CONFLICT (key) DO NOTHING;
