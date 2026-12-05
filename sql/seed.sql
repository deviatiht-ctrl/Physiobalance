-- ============================================
-- PHYSIO BALANCE - DONNÉES INITIALES
-- Exécuter EN DERNIER après tous les autres scripts
-- ============================================

INSERT INTO physiobalance_services (name, description, price_usd, price_htg, duration, category, sort_order) VALUES
('Bilan & Évaluation Kinésithérapeutique', 'Analyse posturale complète, tests articulaires et élaboration de votre plan de rééducation personnalisé.', 65, 8500, '60 min', 'orthopedie', 1),
('Séance de Physiothérapie Orthopédique', 'Rééducation ciblée du dos, des cervicales, des épaules ou des genoux pour restaurer mobilité et force.', 75, 9500, '60 min', 'orthopedie', 2),
('Thérapie Manuelle & Ostéo-Articulaire', 'Mobilisations douces, relâchement myofascial et décompression vertébrale pour soulager les tensions.', 85, 11000, '60 min', 'therapie-manuelle', 3),
('Rééducation Sportive & Récupération', 'Prise en charge des blessures musculaires, récupération active et prévention des récidives.', 95, 12500, '75 min', 'sport', 4),
('Massage Thérapeutique Neuro-Musculaire', 'Détente profonde des chaînes musculaires par pressions progressives et étirements assistés.', 80, 10500, '60 min', 'relaxation', 5),
('Drainage Lymphatique Clinique', 'Technique douce et rythmée visant à réduire les œdèmes, stimuler la circulation et apaiser le corps.', 90, 11500, '75 min', 'relaxation', 6),
('Forfait Rééducation 5 Séances', 'Programme structuré de 5 séances de physiothérapie et suivi évolutif.', 340, 44000, '5 séances', 'forfaits', 7),
('Programme Mobilité & Posture (10 Séances)', 'Accompagnement complet sur 10 séances pour correction posturale et autonomie durable.', 640, 82000, '10 séances', 'forfaits', 8)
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
