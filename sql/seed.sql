-- ============================================
-- PHYSIO BALANCE - DONNÉES INITIALES
-- Exécuter EN DERNIER après tous les autres scripts
-- ============================================

INSERT INTO physiobalance_services (name, description, price_usd, price_htg, duration, category, sort_order) VALUES
('Massage Relaxant', 'Séance individuelle de massage relaxant complet aux huiles apaisantes pour libérer les tensions musculaires et favoriser une détente profonde.', 40, 5200, '60 min', 'massage-relaxant', 1),
('Spécial 3 Séances — Massage Relaxant', 'Offre spéciale de 3 séances de massage relaxant pour un relâchement musculaire durable et un apaisement complet du corps (100 $ USD au lieu de 120 $ USD).', 100, 13000, '3 séances', 'massage-relaxant', 2),
('Massage Amincissant — Forfait 6 Séances', 'Cure amincissante et remodelante de 6 séances incluant : Madérothérapie, Lipocavitation, Vacuum, Sauna Thérapie et Lipolaser.', 150, 19500, '6 séances', 'wood-therapy', 3),
('Massage Amincissant — Forfait 12 Séances', 'Programme intensif de 12 séances incluant : Madérothérapie, Lipocavitation, Vacuum, Sauna Thérapie et Lipolaser pour des résultats optimaux.', 300, 39000, '12 séances', 'wood-therapy', 4)
ON CONFLICT DO NOTHING;

-- Créneaux horaires - Clinique Physio Balance
INSERT INTO physiobalance_time_slots (location, day_of_week, start_time, end_time, max_bookings) VALUES
('Clinique Physio Balance', 1, '08:00', '18:00', 2),
('Clinique Physio Balance', 2, '08:00', '18:00', 2),
('Clinique Physio Balance', 3, '08:00', '18:00', 2),
('Clinique Physio Balance', 4, '08:00', '18:00', 2),
('Clinique Physio Balance', 5, '08:00', '18:00', 2),
('Clinique Physio Balance', 6, '08:00', '16:00', 2)
ON CONFLICT DO NOTHING;

-- Créneaux horaires - À domicile
INSERT INTO physiobalance_time_slots (location, day_of_week, start_time, end_time, max_bookings) VALUES
('Home', 1, '09:00', '17:00', 1),
('Home', 2, '09:00', '17:00', 1),
('Home', 3, '09:00', '17:00', 1),
('Home', 4, '09:00', '17:00', 1),
('Home', 5, '09:00', '17:00', 1),
('Home', 6, '09:00', '15:00', 1)
ON CONFLICT DO NOTHING;

-- Jours fériés
INSERT INTO physiobalance_blocked_dates (date, location, reason) VALUES
('2026-01-01', NULL, 'Jour de l''An'),
('2026-01-02', NULL, 'Jour des Aïeux'),
('2026-05-01', NULL, 'Fête du Travail'),
('2026-05-18', NULL, 'Fête du Drapeau'),
('2026-11-18', NULL, 'Vertières'),
('2026-12-25', NULL, 'Noël')
ON CONFLICT DO NOTHING;
