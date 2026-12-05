-- =============================================
-- Physio Balance — Retire "Head Spa" nan tout email templates
-- Fichye: 20_rename_physiobalance_emails.sql
-- Kouri nan Supabase SQL Editor
-- =============================================
-- REZOUD: Chanje "Physio Balance" -> "Physio Balance" nan titre, subject, footer
-- =============================================

-- Update tout templates ki gen "Physio Balance" -> "Physio Balance"
UPDATE physiobalance_email_templates
SET
  subject = REPLACE(subject, 'Physio Balance', 'Physio Balance'),
  header_title = REPLACE(header_title, 'Physio Balance', 'Physio Balance'),
  header_subtitle = REPLACE(header_subtitle, 'Physio Balance', 'Physio Balance'),
  body_html = REPLACE(body_html, 'Physio Balance', 'Physio Balance'),
  footer_text = REPLACE(footer_text, 'Physio Balance', 'Physio Balance')
WHERE
  subject LIKE '%Physio Balance%'OR header_title LIKE '%Physio Balance%'OR header_subtitle LIKE '%Physio Balance%'OR body_html LIKE '%Physio Balance%'OR footer_text LIKE '%Physio Balance%';

-- Update default values tou
ALTER TABLE physiobalance_email_templates
  ALTER COLUMN header_title SET DEFAULT 'Physio Balance',
  ALTER COLUMN footer_text SET DEFAULT '© {{year}} Physio Balance. Tous droits réservés.';

-- Konfirmasyon
SELECT template_key, subject, header_title, footer_text
FROM physiobalance_email_templates
ORDER BY template_key;
