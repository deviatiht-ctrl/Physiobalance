// ============================================
// Physio Balance — Assistant Clinique de Rééducation & Suivi Patient
// Fournit des recommandations d'exercices de physiothérapie, posture et récupération
// ============================================
(function () {
  'use strict';

  const PHYSIO_REHAB_AREAS = {
    cervicales: {
      name: 'Cervicales & Nuque',
      exercises: ['Rentré du menton 10x3', 'Inclinaisons douces 30s x2', 'Rotation cervicale contrôlée 8x3', 'Ouverture thoracique murale 10x2'],
      tips: ['Maintenir l\'écran à hauteur des yeux', 'Faire une pause mobilité toutes les 45 minutes', 'Appliquer une chaleur douce 15 min le soir'],
      notes: 'Le travail myofascial cervical réduit les céphalées de tension et améliore la mobilité articulaire.'
    },
    dos: {
      name: 'Dos & Colonne Lombaire',
      exercises: ['Chat-vache 10x3', 'Pont fessier (Glute bridge) 12x3', 'Gainage doux 20s x3', 'Bird-Dog 8 par côté x3'],
      tips: ['Éviter la station assise prolongée', 'Fléchir les genoux pour soulever une charge', 'Hydratation régulière 1.5 à 2L/jour'],
      notes: 'La décompression vertébrale et le renforcement profond stabilisent le rachis lombaire.'
    },
    epaule: {
      name: 'Épaule & Coiffe des Rotateurs',
      exercises: ['Pendule de Codman 60s x2', 'Rotation externe élastique 12x3', 'Élévation scapulaire contrôlée 10x3', 'Glissement mural 10x2'],
      tips: ['Éviter les mouvements brusques au-dessus de la tête', 'Respecter le seuil indolore', 'Glace 10 min après effort si sensible'],
      notes: 'La mobilisation scapulo-thoracique progressive restaure l\'amplitude sans surcharge tendineuse.'
    },
    genou: {
      name: 'Genou & Hanche',
      exercises: ['Contraction isométrique quadriceps 10s x10', 'Demi-squat contrôlé 10x3', 'Montée sur marche lente 10x3', 'Abduction hanche allongé 12x3'],
      tips: ['Privilégier le vélo doux ou la marche sur terrain plat', 'Chaussures stables et amortissantes', 'Repos actif 24h entre deux séances intenses'],
      notes: 'Le contrôle neuromusculaire de la hanche protège efficacement l\'articulation du genou.'
    },
    posture: {
      name: 'Posture & Mobilité Globale',
      exercises: ['Respiration diaphragmatique 5 min', 'Extension thoracique sur rouleau 60s', 'Étirement fléchisseurs de hanche 30s x2', 'Marche active 25 min/jour'],
      tips: ['Alterner posture assise et debout', 'Sommeil réparateur sur matelas adapté', 'Hydratation et récupération musculaire'],
      notes: 'L\'équilibre postural durable repose sur la synergie entre mobilité articulaire et tonus profond.'
    },
  };

  const GENERAL_RECOVERY_TIPS = [
    'Respiration lente et diaphragmatique 5 minutes matin et soir pour relâcher le tonus musculaire',
    'Hydratation régulière : 1,5 à 2 litres d\'eau par jour pour favoriser la récupération tissulaire',
    'Échauffement articulaire doux de 5 minutes avant toute activité physique',
    'Respecter 24 à 48h de récupération active après une séance de thérapie manuelle profonde',
    'Maintenir une posture ergonomique au travail (pieds à plat, dos soutenu, épaules relâchées)',
  ];

  const SERVICE_RECOMMENDATIONS = {
    'orthopedie': { focus: ['dos', 'genou', 'epaule'], sessionsPerWeek: 2, restDays: 1, tips: 'Suivre le protocole progressif d\'amplitude et de renforcement sans forcer sur la douleur aiguë.' },
    'therapie-manuelle': { focus: ['cervicales', 'dos'], sessionsPerWeek: 1, restDays: 2, tips: 'Bien s\'hydrater après la séance de thérapie manuelle pour accompagner le relâchement fascial.' },
    'sport': { focus: ['genou', 'epaule', 'posture'], sessionsPerWeek: 2, restDays: 1, tips: 'Respecter les phases de récupération et de réathlétisation progressive avant le retour au terrain.' },
    'relaxation': { focus: ['cervicales', 'posture'], sessionsPerWeek: 1, restDays: 1, tips: 'Privilégier un environnement calme et une respiration profonde après votre séance neuro-musculaire.' },
    'forfaits': { focus: ['dos', 'posture'], sessionsPerWeek: 2, restDays: 1, tips: 'La régularité des séances consolide durablement vos acquis de mobilité.' },
  };

  function esc(s) {
    return (s == null ? '' : String(s)).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  }

  function getMeas(session, key) {
    return session && session.measurements ? (session.measurements[key] || null) : null;
  }

  function calculateBMI(weightKg, heightCm) {
    if (!weightKg || !heightCm) return null;
    const h = heightCm / 100;
    const bmi = weightKg / (h * h);
    return { value: bmi.toFixed(1), category: bmi < 18.5 ? 'Insuffisant' : bmi < 25 ? 'Normal' : bmi < 30 ? 'Surpoids' : 'Élevé' };
  }

  function calculateProgress(sessions) {
    if (!sessions || sessions.length < 2) return null;
    const first = sessions[0];
    const last = sessions[sessions.length - 1];
    const results = {};
    if (first.weight_kg && last.weight_kg) {
      const diff = last.weight_kg - first.weight_kg;
      results.weight = { diff: diff.toFixed(1), percent: ((diff / first.weight_kg) * 100).toFixed(1), perSession: (diff / sessions.length).toFixed(2) };
    }
    ['waist', 'hips', 'thigh', 'arm'].forEach(key => {
      const f = getMeas(first, key);
      const l = getMeas(last, key);
      if (f && l) {
        const diff = l - f;
        results[key] = { diff: diff.toFixed(1), percent: f > 0 ? ((diff / f) * 100).toFixed(1) : '0', perSession: (diff / sessions.length).toFixed(2) };
      }
    });
    return results;
  }

  function getRecommendations(serviceName, sessions) {
    const svcKey = (serviceName || '').toLowerCase();
    let matched = SERVICE_RECOMMENDATIONS.orthopedie;
    if (svcKey.includes('manuelle') || svcKey.includes('cervical') || svcKey.includes('osteo')) matched = SERVICE_RECOMMENDATIONS['therapie-manuelle'];
    else if (svcKey.includes('sport')) matched = SERVICE_RECOMMENDATIONS.sport;
    else if (svcKey.includes('relax') || svcKey.includes('drainage') || svcKey.includes('massage')) matched = SERVICE_RECOMMENDATIONS.relaxation;
    else if (svcKey.includes('forfait') || svcKey.includes('programme')) matched = SERVICE_RECOMMENDATIONS.forfaits;

    const progress = calculateProgress(sessions);
    const areas = matched.focus.map(k => PHYSIO_REHAB_AREAS[k]).filter(Boolean);
    return { service: svcKey, areas, progress, sessionsPerWeek: matched.sessionsPerWeek, restDays: matched.restDays, extraTips: matched.tips || '' };
  }

  function generateReport(serviceName, sessions) {
    const recs = getRecommendations(serviceName, sessions);
    const progress = recs.progress;
    let html = '<div style="display:grid;gap:1rem;">';

    if (progress) {
      html += '<div class="card" style="padding:1rem;border-radius:12px;border:1px solid #DCE8F4;background:#F6FAFD;">';
      html += '<div style="font-weight:700;font-size:1.05rem;margin-bottom:.5rem;color:#090D16;">Indicateurs d\'évolution</div>';
      html += '<div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(120px,1fr));gap:.5rem;">';
      if (progress.weight) {
        const sign = parseFloat(progress.weight.diff) > 0 ? '+' : '';
        html += `<div style="text-align:center;padding:.6rem;border-radius:8px;background:#FFFFFF;border:1px solid #DCE8F4;"><div style="font-size:1.15rem;font-weight:700;color:#1A6FB5;">${sign}${progress.weight.diff} kg</div><div style="font-size:.7rem;color:#52637A;text-transform:uppercase;">Variation</div></div>`;
      }
      ['waist', 'hips', 'thigh', 'arm'].forEach(key => {
        if (progress[key]) {
          const labels = { waist: 'Tronc', hips: 'Bassin', thigh: 'Membre inf.', arm: 'Membre sup.' };
          const sign = parseFloat(progress[key].diff) > 0 ? '+' : '';
          html += `<div style="text-align:center;padding:.6rem;border-radius:8px;background:#FFFFFF;border:1px solid #DCE8F4;"><div style="font-size:1.1rem;font-weight:700;color:#1A6FB5;">${sign}${progress[key].diff} cm</div><div style="font-size:.7rem;color:#52637A;text-transform:uppercase;">${labels[key]}</div></div>`;
        }
      });
      html += '</div></div>';
    }

    if (recs.areas.length) {
      html += '<div class="card" style="padding:1rem;border-radius:12px;border:1px solid #DCE8F4;background:#FFFFFF;">';
      html += '<div style="font-weight:700;font-size:1.05rem;margin-bottom:.6rem;color:#090D16;">Programme d\'exercices recommandé</div>';
      recs.areas.forEach(area => {
        html += `<div style="margin-bottom:.8rem;padding-bottom:.8rem;border-bottom:1px solid #ECF4FB;">`;
        html += `<div style="font-weight:700;color:#1A6FB5;margin-bottom:.35rem;">${esc(area.name)}</div>`;
        html += `<div style="font-size:.85rem;margin:.3rem 0;"><strong>Exercices :</strong> ${area.exercises.map(e => `<span style="display:inline-block;padding:.18rem .55rem;margin:.15rem;border-radius:6px;background:#ECF4FB;color:#0F4C81;font-size:.78rem;font-weight:500;">${esc(e)}</span>`).join('')}</div>`;
        html += `<div style="font-size:.85rem;margin:.3rem 0;"><strong>Hygiène de posture :</strong> ${area.tips.map(d => `<span style="display:inline-block;padding:.18rem .55rem;margin:.15rem;border-radius:6px;background:#F6FAFD;color:#1E293B;border:1px solid #DCE8F4;font-size:.78rem;">${esc(d)}</span>`).join('')}</div>`;
        html += `<div style="font-size:.82rem;color:#52637A;margin-top:.3rem;font-style:italic;">${esc(area.notes)}</div>`;
        html += '</div>';
      });
      html += '</div>';
    }

    html += '<div class="card" style="padding:1rem;border-radius:12px;border:1px solid #DCE8F4;background:#F6FAFD;">';
    html += '<div style="font-weight:700;font-size:1.05rem;margin-bottom:.5rem;color:#090D16;">Conseils généraux de récupération</div>';
    html += '<div style="display:grid;gap:.35rem;">';
    GENERAL_RECOVERY_TIPS.forEach(t => {
      html += `<div style="font-size:.85rem;padding:.45rem .7rem;border-radius:8px;background:#FFFFFF;color:#1E293B;border:1px solid #DCE8F4;">${esc(t)}</div>`;
    });
    html += '</div></div>';

    if (recs.extraTips) {
      html += `<div class="card" style="padding:1rem;border-radius:12px;background:#ECF4FB;border:1px solid #BFE0F7;"><div style="font-weight:700;color:#0F4C81;margin-bottom:.3rem;">Recommandation clinique</div><div style="font-size:.85rem;color:#090D16;">${esc(recs.extraTips)}</div></div>`;
    }

    html += `<div style="font-size:.78rem;color:#52637A;text-align:center;padding:.5rem;">Généré automatiquement par l'assistant clinique Physio Balance</div>`;
    html += '</div>';
    return html;
  }

  function renderAssistant(container, serviceName, sessions, clientName) {
    const hasData = sessions && sessions.length > 0;
    container.innerHTML = `
      <div class="card" style="margin-bottom:1rem;">
        <div class="card-title" style="display:flex;align-items:center;gap:.5rem;">
          <i data-lucide="activity" style="width:20px;height:20px;color:#1A6FB5;"></i>
          Assistant Clinique — Recommandations Physio Balance
        </div>
        <div style="color:#52637A;font-size:.85rem;margin-bottom:.75rem;">
          Suivi thérapeutique de ${esc(clientName || 'patient')} pour : <strong>${esc(serviceName || 'Soin')}</strong>
        </div>
        ${hasData ? generateReport(serviceName, sessions, clientName) : '<div class="empty" style="padding:2rem;text-align:center;color:#52637A;">Aucune séance enregistrée. L\'assistant générera un plan d\'exercices dès la première séance.</div>'}
      </div>
    `;
    if (window.lucide) lucide.createIcons();
  }

  window.physiobalanceAI = {
    renderAssistant,
    getRecommendations,
    calculateProgress,
    calculateBMI,
    generateReport,
  };
})();
