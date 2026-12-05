-- ============================================================
-- Physio Balance — Feuille de diagnostic Head Spa
-- Fichier: 25_head_spa_diagnostic_form.sql
-- SAFE: idempotent, depends on 23_consent_forms.sql
-- ============================================================

-- Make sure the generic consent form tables exist first
-- (run 23_consent_forms.sql before this file)

-- Upsert the Head Spa diagnostic form template (idempotent without requiring a UNIQUE constraint)
-- The fields array is FLAT because consent-forms.js renders each item sequentially.
-- Sections are rendered as "type": "section" headers.
DO $$
DECLARE
  v_form_title TEXT := 'BILAN INITIAL DE PHYSIOTHÉRAPIE & POSTURE';
  v_fields JSONB := '[
    { "type": "section", "label": "1. Informations du Patient" },
    { "type": "text",     "label": "Nom",                 "required": true },
    { "type": "text",     "label": "Prénom",              "required": true },
    { "type": "date",     "label": "Date de naissance",   "required": true },
    { "type": "textarea", "label": "Adresse",             "required": false },
    { "type": "text",     "label": "Téléphone",           "required": true },
    { "type": "text",     "label": "E-mail",              "required": false },

    { "type": "section", "label": "2. Motif de Consultation & Zone Ciblée" },
    { "type": "checkbox", "label": "Zones concernées", "options": ["Cervicales / Nuque", "Dos / Lombaires", "Épaule", "Genou / Hanche", "Cheville / Poignet", "Posture globale"], "required": false },
    { "type": "checkbox", "label": "Intensité ressentie", "options": ["Légère (1-3)", "Modérée (4-6)", "Intense (7-10)"], "required": false },

    { "type": "section", "label": "3. Antécédents & Activité" },
    { "type": "checkbox", "label": "Niveau d''activité physique", "options": ["Sédentaire", "Modéré", "Sportif régulier", "Athlète"], "required": false },
    { "type": "textarea", "label": "Antécédents médicaux ou chirurgicaux",  "required": false },

    { "type": "section", "label": "4. Objectifs Thérapeutiques" },
    { "type": "checkbox", "label": "Objectifs principaux", "options": ["Soulagement de la douleur", "Gain d''amplitude articulaire", "Rééducation post-opératoire", "Récupération sportive", "Correction posturale", "Relaxation musculaire"], "required": false },

    { "type": "section", "label": "5. Consentement Clinique" },
    { "type": "radio",    "label": "J''autorise le suivi clinique et l''évaluation par le physiothérapeute", "options": ["Oui, j''autorise le suivi clinique.", "Non."], "required": true },

    { "type": "section", "label": "7. Diagnostic du praticien" },
    { "type": "textarea", "label": "Analyse du cuir chevelu",  "required": false },
    { "type": "textarea", "label": "Type de soin recommandé",  "required": false },
    { "type": "textarea", "label": "Fréquence des séances",    "required": false },

    { "type": "section", "label": "8. Plan de traitement" },
    { "type": "textarea", "label": "Soin effectué",            "required": false },
    { "type": "text",     "label": "Durée",                    "required": false },
    { "type": "checkbox", "label": "Techniques utilisées",     "options": ["Massage", "Gommage", "Sérum", "Autre"], "required": false },

    { "type": "section", "label": "9. Conseils après soin / recommandations" },
    { "type": "textarea", "label": "Conseils après soin / recommandations", "required": false }
  ]'::jsonb;
  v_existing_id UUID;
BEGIN
  SELECT id INTO v_existing_id
  FROM physiobalance_form_templates
  WHERE title = v_form_title
  LIMIT 1;

  IF v_existing_id IS NOT NULL THEN
    UPDATE physiobalance_form_templates
    SET
      description = 'Formulaire de diagnostic et consentement média à remplir avant chaque soin Head Spa.',
      form_type = 'diagnostic-head-spa',
      service_category = 'head spa',
      applies_to_all = false,
      fields = v_fields,
      is_active = true,
      updated_at = now()
    WHERE id = v_existing_id;
  ELSE
    INSERT INTO physiobalance_form_templates (
      title,
      description,
      form_type,
      service_category,
      applies_to_all,
      fields,
      is_active
    ) VALUES (
      v_form_title,
      'Formulaire de diagnostic et consentement média à remplir avant chaque soin Head Spa.',
      'diagnostic-head-spa',
      'head spa',
      false,
      v_fields,
      true
    );
  END IF;
END $$;

-- ============================================================
-- DONE
-- ============================================================
SELECT ' 25_head_spa_diagnostic_form.sql appliqué avec succès' AS status;
