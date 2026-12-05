-- ============================================
-- PHYSIO BALANCE - SCHÉMA DE BASE DE DONNÉES
-- Exécuter après admin.sql
-- ============================================

-- ============================================
-- TABLES PRINCIPALES
-- ============================================

-- Table des profils utilisateurs
CREATE TABLE IF NOT EXISTS physiobalance_profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT UNIQUE,
    full_name TEXT,
    phone TEXT,
    address TEXT,
    avatar_url TEXT,
    role TEXT DEFAULT 'user' CHECK (role IN ('user', 'admin', 'therapist')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table des services disponibles
CREATE TABLE IF NOT EXISTS physiobalance_services (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    description TEXT,
    price_usd DECIMAL(10, 2) NOT NULL,
    price_htg DECIMAL(10, 2) NOT NULL,
    duration TEXT,
    category TEXT DEFAULT 'headspa' CHECK (category IN ('headspa', 'package', 'cure')),
    image_url TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    sort_order INTEGER DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table des réservations
CREATE TABLE IF NOT EXISTS physiobalance_reservations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    user_email TEXT NOT NULL,
    user_name TEXT,
    service TEXT NOT NULL,
    service_id UUID REFERENCES physiobalance_services(id) ON DELETE SET NULL,
    location TEXT NOT NULL CHECK (location IN ('Spa', 'Home', 'Clinique Physio Balance')),
    date DATE NOT NULL,
    time TIME NOT NULL,
    id_type TEXT,
    id_number TEXT,
    notes TEXT,
    status TEXT DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'AWAITING_PAYMENT', 'CONFIRMED', 'COMPLETED', 'CANCELLED', 'NO_SHOW')),
    total_amount_usd DECIMAL(10, 2),
    total_amount_htg DECIMAL(10, 2),
    payment_status TEXT DEFAULT 'UNPAID' CHECK (payment_status IN ('UNPAID', 'PARTIAL', 'PAID', 'REFUNDED')),
    therapist_id UUID REFERENCES physiobalance_profiles(id) ON DELETE SET NULL,
    therapist_notes TEXT,
    reminder_sent BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table des paiements
CREATE TABLE IF NOT EXISTS physiobalance_payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reservation_id UUID REFERENCES physiobalance_reservations(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    amount_usd DECIMAL(10, 2),
    amount_htg DECIMAL(10, 2),
    payment_method TEXT CHECK (payment_method IN ('CASH', 'CARD', 'MONCASH', 'NATCASH', 'BANK_TRANSFER', 'STRIPE')),
    payment_reference TEXT,
    status TEXT DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'COMPLETED', 'FAILED', 'REFUNDED')),
    paid_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table des créneaux horaires disponibles
CREATE TABLE IF NOT EXISTS physiobalance_time_slots (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    location TEXT NOT NULL,
    day_of_week INTEGER CHECK (day_of_week BETWEEN 0 AND 6),
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    is_available BOOLEAN DEFAULT TRUE,
    max_bookings INTEGER DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table des jours fériés / fermetures exceptionnelles
CREATE TABLE IF NOT EXISTS physiobalance_blocked_dates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    date DATE NOT NULL,
    location TEXT,
    reason TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table des posts (pour le fil "Suivre")
CREATE TABLE IF NOT EXISTS physiobalance_posts (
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
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table des likes
CREATE TABLE IF NOT EXISTS physiobalance_likes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id UUID REFERENCES physiobalance_posts(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(post_id, user_id)
);

-- Table des abonnés
CREATE TABLE IF NOT EXISTS physiobalance_subscribers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id)
);

-- Table des messages de chat (conversation client-admin)
CREATE TABLE IF NOT EXISTS physiobalance_chat_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reservation_id UUID REFERENCES physiobalance_reservations(id) ON DELETE CASCADE,
    sender_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    sender_email TEXT,
    sender_role TEXT CHECK (sender_role IN ('client', 'admin')),
    message TEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table des notifications
CREATE TABLE IF NOT EXISTS physiobalance_notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    type TEXT CHECK (type IN ('reservation_confirmed', 'reservation_reminder', 'reservation_cancelled', 'payment_received', 'new_message', 'promo')),
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    data JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table des avis clients
CREATE TABLE IF NOT EXISTS physiobalance_reviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reservation_id UUID REFERENCES physiobalance_reservations(id) ON DELETE SET NULL,
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    user_name TEXT,
    rating INTEGER CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    is_approved BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table des codes promo
CREATE TABLE IF NOT EXISTS physiobalance_promo_codes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT UNIQUE NOT NULL,
    discount_type TEXT CHECK (discount_type IN ('percentage', 'fixed_usd', 'fixed_htg')),
    discount_value DECIMAL(10, 2) NOT NULL,
    min_purchase_usd DECIMAL(10, 2),
    max_uses INTEGER,
    uses_count INTEGER DEFAULT 0,
    valid_from TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    valid_until TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Table des produits (boutique)
CREATE TABLE IF NOT EXISTS physiobalance_products (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    description TEXT,
    price_usd DECIMAL(10, 2) NOT NULL,
    price_htg DECIMAL(10, 2) NOT NULL,
    stock_quantity INTEGER DEFAULT 0,
    category TEXT DEFAULT 'general',
    image_urls TEXT[],
    is_active BOOLEAN DEFAULT TRUE,
    sort_order INTEGER DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- INDEXES pour optimiser les requêtes
-- ============================================

CREATE INDEX IF NOT EXISTS idx_profiles_email ON physiobalance_profiles(email);
CREATE INDEX IF NOT EXISTS idx_profiles_role ON physiobalance_profiles(role);
CREATE INDEX IF NOT EXISTS idx_reservations_user_id ON physiobalance_reservations(user_id);
CREATE INDEX IF NOT EXISTS idx_reservations_date ON physiobalance_reservations(date);
CREATE INDEX IF NOT EXISTS idx_reservations_status ON physiobalance_reservations(status);
CREATE INDEX IF NOT EXISTS idx_reservations_created_at ON physiobalance_reservations(created_at);
CREATE INDEX IF NOT EXISTS idx_payments_reservation_id ON physiobalance_payments(reservation_id);
CREATE INDEX IF NOT EXISTS idx_payments_user_id ON physiobalance_payments(user_id);
CREATE INDEX IF NOT EXISTS idx_chat_messages_reservation_id ON physiobalance_chat_messages(reservation_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON physiobalance_notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_posts_created_at ON physiobalance_posts(created_at);
CREATE INDEX IF NOT EXISTS idx_posts_type ON physiobalance_posts(type);
CREATE INDEX IF NOT EXISTS idx_likes_post_id ON physiobalance_likes(post_id);
CREATE INDEX IF NOT EXISTS idx_services_category ON physiobalance_services(category);
CREATE INDEX IF NOT EXISTS idx_services_is_active ON physiobalance_services(is_active);
CREATE INDEX IF NOT EXISTS idx_products_category ON physiobalance_products(category);
CREATE INDEX IF NOT EXISTS idx_products_is_active ON physiobalance_products(is_active);

-- ============================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================

ALTER TABLE physiobalance_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_services ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_reservations ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_time_slots ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_blocked_dates ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_likes ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_subscribers ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_chat_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_promo_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_products ENABLE ROW LEVEL SECURITY;

-- ============================================
-- POLICIES - PROFILES
-- ============================================

DROP POLICY IF EXISTS "profiles_select_own" ON physiobalance_profiles;
CREATE POLICY "profiles_select_own" ON physiobalance_profiles
    FOR SELECT USING (auth.uid() = id);

DROP POLICY IF EXISTS "profiles_update_own" ON physiobalance_profiles;
CREATE POLICY "profiles_update_own" ON physiobalance_profiles
    FOR UPDATE USING (auth.uid() = id);

DROP POLICY IF EXISTS "profiles_insert_own" ON physiobalance_profiles;
CREATE POLICY "profiles_insert_own" ON physiobalance_profiles
    FOR INSERT WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "profiles_admin_all" ON physiobalance_profiles;
CREATE POLICY "profiles_admin_all" ON physiobalance_profiles
    FOR ALL USING (public.physiobalance_is_admin());

-- ============================================
-- POLICIES - SERVICES (public read)
-- ============================================

DROP POLICY IF EXISTS "services_public_read" ON physiobalance_services;
CREATE POLICY "services_public_read" ON physiobalance_services
    FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS "services_admin_all" ON physiobalance_services;
CREATE POLICY "services_admin_all" ON physiobalance_services
    FOR ALL USING (public.physiobalance_is_admin());

-- ============================================
-- POLICIES - RESERVATIONS
-- ============================================

DROP POLICY IF EXISTS "reservations_select_own" ON physiobalance_reservations;
CREATE POLICY "reservations_select_own" ON physiobalance_reservations
    FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "reservations_insert_own" ON physiobalance_reservations;
CREATE POLICY "reservations_insert_own" ON physiobalance_reservations
    FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "reservations_update_own" ON physiobalance_reservations;
CREATE POLICY "reservations_update_own" ON physiobalance_reservations
    FOR UPDATE USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "reservations_admin_all" ON physiobalance_reservations;
CREATE POLICY "reservations_admin_all" ON physiobalance_reservations
    FOR ALL USING (public.physiobalance_is_admin());

-- ============================================
-- POLICIES - PAYMENTS
-- ============================================

DROP POLICY IF EXISTS "payments_select_own" ON physiobalance_payments;
CREATE POLICY "payments_select_own" ON physiobalance_payments
    FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "payments_admin_all" ON physiobalance_payments;
CREATE POLICY "payments_admin_all" ON physiobalance_payments
    FOR ALL USING (public.physiobalance_is_admin());

-- ============================================
-- POLICIES - TIME_SLOTS (public read)
-- ============================================

DROP POLICY IF EXISTS "time_slots_public_read" ON physiobalance_time_slots;
CREATE POLICY "time_slots_public_read" ON physiobalance_time_slots
    FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS "time_slots_admin_all" ON physiobalance_time_slots;
CREATE POLICY "time_slots_admin_all" ON physiobalance_time_slots
    FOR ALL USING (public.physiobalance_is_admin());

-- ============================================
-- POLICIES - BLOCKED_DATES (public read)
-- ============================================

DROP POLICY IF EXISTS "blocked_dates_public_read" ON physiobalance_blocked_dates;
CREATE POLICY "blocked_dates_public_read" ON physiobalance_blocked_dates
    FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS "blocked_dates_admin_all" ON physiobalance_blocked_dates;
CREATE POLICY "blocked_dates_admin_all" ON physiobalance_blocked_dates
    FOR ALL USING (public.physiobalance_is_admin());

-- ============================================
-- POLICIES - POSTS
-- ============================================

DROP POLICY IF EXISTS "posts_public_read" ON physiobalance_posts;
CREATE POLICY "posts_public_read" ON physiobalance_posts
    FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS "posts_insert_authenticated" ON physiobalance_posts;
CREATE POLICY "posts_insert_authenticated" ON physiobalance_posts
    FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "posts_admin_all" ON physiobalance_posts;
CREATE POLICY "posts_admin_all" ON physiobalance_posts
    FOR ALL USING (public.physiobalance_is_admin());

-- ============================================
-- POLICIES - LIKES
-- ============================================

DROP POLICY IF EXISTS "likes_public_read" ON physiobalance_likes;
CREATE POLICY "likes_public_read" ON physiobalance_likes
    FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS "likes_insert_own" ON physiobalance_likes;
CREATE POLICY "likes_insert_own" ON physiobalance_likes
    FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "likes_delete_own" ON physiobalance_likes;
CREATE POLICY "likes_delete_own" ON physiobalance_likes
    FOR DELETE USING (auth.uid() = user_id);

-- ============================================
-- POLICIES - SUBSCRIBERS
-- ============================================

DROP POLICY IF EXISTS "subscribers_public_count" ON physiobalance_subscribers;
CREATE POLICY "subscribers_public_count" ON physiobalance_subscribers
    FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS "subscribers_insert_own" ON physiobalance_subscribers;
CREATE POLICY "subscribers_insert_own" ON physiobalance_subscribers
    FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "subscribers_delete_own" ON physiobalance_subscribers;
CREATE POLICY "subscribers_delete_own" ON physiobalance_subscribers
    FOR DELETE USING (auth.uid() = user_id);

-- ============================================
-- POLICIES - CHAT_MESSAGES
-- ============================================

DROP POLICY IF EXISTS "chat_messages_select_own" ON physiobalance_chat_messages;
CREATE POLICY "chat_messages_select_own" ON physiobalance_chat_messages
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM physiobalance_reservations
            WHERE physiobalance_reservations.id = physiobalance_chat_messages.reservation_id
            AND physiobalance_reservations.user_id = auth.uid()
        )
    );

DROP POLICY IF EXISTS "chat_messages_insert_own" ON physiobalance_chat_messages;
CREATE POLICY "chat_messages_insert_own" ON physiobalance_chat_messages
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM physiobalance_reservations
            WHERE physiobalance_reservations.id = physiobalance_chat_messages.reservation_id
            AND physiobalance_reservations.user_id = auth.uid()
        )
    );

DROP POLICY IF EXISTS "chat_messages_admin_all" ON physiobalance_chat_messages;
CREATE POLICY "chat_messages_admin_all" ON physiobalance_chat_messages
    FOR ALL USING (public.physiobalance_is_admin());

-- ============================================
-- POLICIES - NOTIFICATIONS
-- ============================================

DROP POLICY IF EXISTS "notifications_select_own" ON physiobalance_notifications;
CREATE POLICY "notifications_select_own" ON physiobalance_notifications
    FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "notifications_update_own" ON physiobalance_notifications;
CREATE POLICY "notifications_update_own" ON physiobalance_notifications
    FOR UPDATE USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "notifications_admin_insert" ON physiobalance_notifications;
CREATE POLICY "notifications_admin_insert" ON physiobalance_notifications
    FOR INSERT WITH CHECK (public.physiobalance_is_admin());

-- ============================================
-- POLICIES - REVIEWS
-- ============================================

DROP POLICY IF EXISTS "reviews_public_read" ON physiobalance_reviews;
CREATE POLICY "reviews_public_read" ON physiobalance_reviews
    FOR SELECT USING (is_approved = TRUE);

DROP POLICY IF EXISTS "reviews_insert_own" ON physiobalance_reviews;
CREATE POLICY "reviews_insert_own" ON physiobalance_reviews
    FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "reviews_admin_all" ON physiobalance_reviews;
CREATE POLICY "reviews_admin_all" ON physiobalance_reviews
    FOR ALL USING (public.physiobalance_is_admin());

-- ============================================
-- POLICIES - PROMO_CODES
-- ============================================

DROP POLICY IF EXISTS "promo_codes_public_read" ON physiobalance_promo_codes;
CREATE POLICY "promo_codes_public_read" ON physiobalance_promo_codes
    FOR SELECT USING (is_active = TRUE AND (valid_until IS NULL OR valid_until > NOW()));

DROP POLICY IF EXISTS "promo_codes_admin_all" ON physiobalance_promo_codes;
CREATE POLICY "promo_codes_admin_all" ON physiobalance_promo_codes
    FOR ALL USING (public.physiobalance_is_admin());

-- ============================================
-- POLICIES - PRODUCTS
-- ============================================

DROP POLICY IF EXISTS "products_public_read" ON physiobalance_products;
CREATE POLICY "products_public_read" ON physiobalance_products
    FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS "products_admin_all" ON physiobalance_products;
CREATE POLICY "products_admin_all" ON physiobalance_products
    FOR ALL USING (public.physiobalance_is_admin());

-- ============================================
-- TRIGGERS pour updated_at automatique
-- ============================================

CREATE OR REPLACE FUNCTION physiobalance_update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS update_profiles_updated_at ON physiobalance_profiles;
CREATE TRIGGER update_profiles_updated_at
    BEFORE UPDATE ON physiobalance_profiles
    FOR EACH ROW
    EXECUTE FUNCTION physiobalance_update_updated_at_column();

DROP TRIGGER IF EXISTS update_services_updated_at ON physiobalance_services;
CREATE TRIGGER update_services_updated_at
    BEFORE UPDATE ON physiobalance_services
    FOR EACH ROW
    EXECUTE FUNCTION physiobalance_update_updated_at_column();

DROP TRIGGER IF EXISTS update_reservations_updated_at ON physiobalance_reservations;
CREATE TRIGGER update_reservations_updated_at
    BEFORE UPDATE ON physiobalance_reservations
    FOR EACH ROW
    EXECUTE FUNCTION physiobalance_update_updated_at_column();

DROP TRIGGER IF EXISTS update_posts_updated_at ON physiobalance_posts;
CREATE TRIGGER update_posts_updated_at
    BEFORE UPDATE ON physiobalance_posts
    FOR EACH ROW
    EXECUTE FUNCTION physiobalance_update_updated_at_column();

DROP TRIGGER IF EXISTS update_products_updated_at ON physiobalance_products;
CREATE TRIGGER update_products_updated_at
    BEFORE UPDATE ON physiobalance_products
    FOR EACH ROW
    EXECUTE FUNCTION physiobalance_update_updated_at_column();

-- ============================================
-- TRIGGER pour créer automatiquement un profil à l'inscription
-- ============================================

CREATE OR REPLACE FUNCTION physiobalance_handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.physiobalance_profiles (id, email, full_name)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data ->> 'full_name', '')
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION physiobalance_handle_new_user();
