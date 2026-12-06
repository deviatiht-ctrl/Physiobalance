/**
 * Physio Balance — CONCIERGE IA WHATSAPP (GOOGLE GEMINI 3 FLASH)
 * 
 * Capacités clés :
 * 1. Synchronisation EN DIRECT avec Supabase : tout changement de prix et description sur le site est connu instantanément.
 * 2. Compréhension totale du Créole Haïtien (Kreyòl) et du Français.
 * 3. Ton 100% HUMAIN, raffiné, chaleureux et respectueux (standing d'institut haut de gamme).
 * 4. Présentation détaillée des soins : tarifs AVEC descriptions complètes de ce qui est inclus.
 * 5. Formatage WhatsApp impeccable (gras avec une seule étoile *texte*, ZÉRO double étoile **).
 * 6. Redirection bienveillante avec mise en attente vers un responsable si question complexe ou inconnue.
 * 7. Enregistrement automatique des numéros de téléphone et suivi des conversations / réservations (Leads).
 * 8. Envoi automatique de la Grille Tarifaire / Catalogue PDF lors des demandes de prix.
 * 9. Mémoire conversationnelle multi-tours par numéro de téléphone.
 * 10. Alerte instantanée au responsable sur le WhatsApp Physio Balance (+509 3368-8796 / 3882-6099).
 */

const SUPABASE_URL = process.env.SUPABASE_URL || 'https://oykuhhogcdbmoybskexd.supabase.co';
const SUPABASE_KEY = process.env.SUPABASE_ANON_KEY || 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im95a3VoaG9nY2RibW95YnNrZXhkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODA5MTk1OTksImV4cCI6MjA5NjQ5NTU5OX0.xbIdgA6-DCILYkDQcl_VzWgz7HmIlHYhmRp0u_a87F4';

let dynamicApiKey = process.env.GEMINI_API_KEY || "";
let cachedGeminiConfig = null;
let lastGeminiConfigFetch = 0;

async function getGeminiConfig() {
  const now = Date.now();
  if (cachedGeminiConfig && (now - lastGeminiConfigFetch < 15000)) {
    return cachedGeminiConfig;
  }
  try {
    const res = await fetch(SUPABASE_URL + '/rest/v1/physiobalance_settings?key=eq.gemini_config', {
      headers: {
        apikey: SUPABASE_KEY,
        Authorization: 'Bearer ' + SUPABASE_KEY
      }
    });
    if (res.ok) {
      const data = await res.json();
      if (data && data[0] && data[0].value) {
        cachedGeminiConfig = data[0].value;
        lastGeminiConfigFetch = now;
        if (cachedGeminiConfig.api_key) {
          dynamicApiKey = cachedGeminiConfig.api_key;
        }
        return cachedGeminiConfig;
      }
    }
  } catch(e) {
    console.warn('Could not load gemini_config from settings:', e.message);
  }
  return cachedGeminiConfig || {};
}

async function getGeminiApiKey() {
  if (dynamicApiKey) return dynamicApiKey;
  const cfg = await getGeminiConfig();
  return cfg.api_key || dynamicApiKey || "";
}

const PhysioBalance_KNOWLEDGE_BASE = {
  name: "Physio Balance",
  location: "Angle des Rues Rebecca et Darguin, Pétion-Ville, Haïti (cadre privé sécurisé avec parking clientèle surveillé)",
  phone: "+509 3368-8796 / 3882-6099",
  openingHours: "Tous les jours (Lundi au Dimanche, 7j/7) de 07h00 à 17h00 (7h du matin à 5h de l'après-midi)",
  bookingUrl: "https://physiobalance.ht/pages/reservation-v2.html",
  paymentPolicy: "Acompte obligatoire de 50% par MonCash (+509 3368-8796 / 3882-6099), NatCash (+509 3368-8796 / 3882-6099) ou Virement Bancaire (Sogebank, Unibank, BNC) pour bloquer la réservation.",
  videoOption: {
    public_price: "500 HTG (Autorisé Réseaux Sociaux)",
    private_price: "1 000 HTG (Usage Privé Exclusif WhatsApp sans diffusion)",
    description: "Captation esthétique haute définition 4K de votre rituel de soin."
  }
};

// --------------------------------------------
// FORMATAGE POUR WHATSAPP (SUPPRESSION DES MARQUEURS IA ROBOTIQUES)
// --------------------------------------------
function formatForWhatsApp(text) {
  if (!text || typeof text !== 'string') return '';
  return text
    // Remplacement du gras markdown **texte** par le gras WhatsApp *texte*
    .replace(/\*\*(.*?)\*\*/g, '*$1*')
    // Remplacement de l'italique markdown __texte__ par _texte_
    .replace(/__(.*?)__/g, '_$1_')
    // Remplacement des titres markdown ### Titre par *Titre*
    .replace(/^#{1,6}\s*(.+)$/gm, '*$1*')
    // Nettoyage des backticks
    .replace(/```[a-z]*\n?/gi, '')
    .replace(/`/g, '')
    // Tirets de liste markdown remplacés par de belles puces
    .replace(/^(\s*)[-*]\s+/gm, '$1• ')
    // Élimination absolue de tout résidu de double astérisque
    .replace(/\*\*/g, '*')
    // Normalisation des sauts de ligne
    .replace(/\n{3,}/g, '\n\n')
    .trim();
}

// --------------------------------------------
// SYNCHRONISATION EN DIRECT DES SERVICES SUPABASE (AVEC DESCRIPTIONS)
// --------------------------------------------
let cachedServices = null;
let lastServicesFetch = 0;

async function getLiveServices() {
  const now = Date.now();
  if (cachedServices && (now - lastServicesFetch < 45000)) {
    return cachedServices;
  }
  try {
    const res = await fetch(SUPABASE_URL + '/rest/v1/physiobalance_services?select=name,price_htg,price_usd,duration,category,description&is_active=eq.true&order=sort_order.asc', {
      headers: {
        apikey: SUPABASE_KEY,
        Authorization: 'Bearer ' + SUPABASE_KEY
      }
    });
    if (res.ok) {
      const data = await res.json();
      if (Array.isArray(data) && data.length) {
        cachedServices = data;
        lastServicesFetch = now;
        return cachedServices;
      }
    }
  } catch (err) {
    console.warn('[Concierge Live Services] Supabase fetch error:', err.message);
  }
  return cachedServices || [];
}

// --------------------------------------------
// GESTION DU CATALOGUE / GRILLE TARIFAIRE PDF
// --------------------------------------------
let cachedPdfConfig = null;
let lastPdfConfigFetch = 0;

async function getConciergePdfConfig() {
  const now = Date.now();
  if (cachedPdfConfig && (now - lastPdfConfigFetch < 30000)) {
    return cachedPdfConfig;
  }
  try {
    const res = await fetch(SUPABASE_URL + '/rest/v1/physiobalance_settings?key=eq.concierge_price_pdf', {
      headers: {
        apikey: SUPABASE_KEY,
        Authorization: 'Bearer ' + SUPABASE_KEY
      }
    });
    if (res.ok) {
      const data = await res.json();
      if (data && data[0] && data[0].value) {
        let val = data[0].value;
        if (typeof val === 'string') {
          try { val = JSON.parse(val); } catch(e){}
        }
        cachedPdfConfig = val;
        lastPdfConfigFetch = now;
        return cachedPdfConfig;
      }
    }
  } catch(e) {
    console.warn('[Concierge PDF] Load error:', e.message);
  }
  return cachedPdfConfig || null;
}

// --------------------------------------------
// ENREGISTREMENT & SUIVI DES CONVERSATIONS / CLIENTS (LEADS)
// --------------------------------------------
let cachedLeads = null;
let lastLeadsFetch = 0;

async function getConciergeLeads() {
  const now = Date.now();
  if (cachedLeads && (now - lastLeadsFetch < 10000)) {
    return cachedLeads;
  }
  try {
    const res = await fetch(SUPABASE_URL + '/rest/v1/physiobalance_settings?key=eq.concierge_leads', {
      headers: {
        apikey: SUPABASE_KEY,
        Authorization: 'Bearer ' + SUPABASE_KEY
      }
    });
    if (res.ok) {
      const data = await res.json();
      if (data && data[0] && data[0].value) {
        let val = data[0].value;
        if (typeof val === 'string') {
          try { val = JSON.parse(val); } catch(e){}
        }
        if (Array.isArray(val)) {
          cachedLeads = val;
          lastLeadsFetch = now;
          return cachedLeads;
        }
      }
    }
  } catch(e) {
    console.warn('[Concierge Leads] Fetch error:', e.message);
  }
  return cachedLeads || [];
}

async function saveOrUpdateConciergeLead({ phone, clientName = null, message, reply, status = null, intent = null }) {
  const cleanPhone = String(phone || '').replace(/\D/g, '');
  if (!cleanPhone) return;

  try {
    const leads = await getConciergeLeads();
    const existingIndex = leads.findIndex(l => l.phone === cleanPhone);
    const nowIso = new Date().toISOString();

    // Détection éventuelle du nom du client dans le message
    let detectedName = clientName;
    if (!detectedName && message) {
      const nameMatch = message.match(/(?:mwen rele|m rele|non mwen se|nom\s*:?|je suis|je m'appelle)\s+([A-Za-zÀ-ÿ\s]{2,30})/i);
      if (nameMatch && nameMatch[1]) {
        detectedName = nameMatch[1].trim();
      }
    }

    let currentStatus = status;
    if (!currentStatus) {
      if (existingIndex >= 0) {
        currentStatus = leads[existingIndex].status || 'ia_en_cours';
      } else {
        currentStatus = 'fenk_ekri';
      }
    }

    const updatedLead = {
      phone: cleanPhone,
      client_name: detectedName || (existingIndex >= 0 ? leads[existingIndex].client_name : null) || ('Client +' + (cleanPhone.length === 8 ? ('509' + cleanPhone) : cleanPhone)),
      status: currentStatus,
      last_message: message || (existingIndex >= 0 ? leads[existingIndex].last_message : ''),
      last_response: reply || (existingIndex >= 0 ? leads[existingIndex].last_response : ''),
      intent: intent || (existingIndex >= 0 ? leads[existingIndex].intent : 'general'),
      created_at: (existingIndex >= 0 ? leads[existingIndex].created_at : nowIso),
      updated_at: nowIso
    };

    if (existingIndex >= 0) {
      leads[existingIndex] = updatedLead;
    } else {
      leads.unshift(updatedLead);
    }

    // Conservation des 100 contacts les plus récents
    const trimmedLeads = leads.slice(0, 100);
    cachedLeads = trimmedLeads;
    lastLeadsFetch = Date.now();

    await fetch(SUPABASE_URL + '/rest/v1/physiobalance_settings?on_conflict=key', {
      method: 'POST',
      headers: {
        apikey: SUPABASE_KEY,
        Authorization: 'Bearer ' + SUPABASE_KEY,
        'Content-Type': 'application/json',
        'Prefer': 'resolution=merge-duplicates,return=minimal'
      },
      body: JSON.stringify({
        id: 'concierge_leads',
        key: 'concierge_leads',
        value: trimmedLeads,
        description: 'Liste des clients & conversations WhatsApp Concierge IA',
        updated_at: nowIso
      })
    });
  } catch(e) {
    console.warn('[Concierge Leads] Save error:', e.message);
  }
}

// --------------------------------------------
// MÉMOIRE CONVERSATIONNELLE MULTI-TOURS
// --------------------------------------------
const clientConversations = new Map();

function getConversationHistory(phone) {
  const cleanPhone = String(phone || '').replace(/\D/g, '');
  if (!cleanPhone) return [];
  if (!clientConversations.has(cleanPhone)) {
    clientConversations.set(cleanPhone, []);
  }
  return clientConversations.get(cleanPhone);
}

function recordTurn(phone, role, text) {
  const cleanPhone = String(phone || '').replace(/\D/g, '');
  if (!cleanPhone || !text) return;
  const history = getConversationHistory(cleanPhone);
  history.push({ role, parts: [{ text: String(text).trim() }] });
  if (history.length > 12) {
    history.splice(0, 2);
  }
}

// --------------------------------------------
// GESTION DU FUSEAU HORAIRE D'HAÏTI (AMERICA/PORT-AU-PRINCE, UTC-5)
// --------------------------------------------
function getHaitiTimeContext() {
  try {
    const now = new Date();
    const formatter = new Intl.DateTimeFormat('en-US', {
      timeZone: 'America/Port-au-Prince',
      hour: 'numeric',
      minute: 'numeric',
      hour12: false
    });
    const parts = formatter.formatToParts(now);
    const hourPart = parts.find(p => p.type === 'hour')?.value;
    const minutePart = parts.find(p => p.type === 'minute')?.value;
    const hour = parseInt(hourPart, 10);
    const isMorning = hour >= 5 && hour < 12; // 05h00 -> 11h59
    return {
      hour,
      minute: parseInt(minutePart, 10),
      isMorning,
      timeString: `${String(hour).padStart(2, '0')}h${minutePart || '00'}`,
      creoleGreeting: isMorning ? 'Bonjou' : 'Bonswa',
      frenchGreeting: isMorning ? 'Bonjour' : 'Bonsoir'
    };
  } catch (e) {
    const utcHour = new Date().getUTCHours();
    const haitiHour = (utcHour - 5 + 24) % 24;
    const isMorning = haitiHour >= 5 && haitiHour < 12;
    return {
      hour: haitiHour,
      minute: 0,
      isMorning,
      timeString: `${String(haitiHour).padStart(2, '0')}h00`,
      creoleGreeting: isMorning ? 'Bonjou' : 'Bonswa',
      frenchGreeting: isMorning ? 'Bonjour' : 'Bonsoir'
    };
  }
}

// --------------------------------------------
// PROMPT SYSTÈME DYNAMIQUE (PRIX & DESCRIPTIONS EN DIRECT)
// --------------------------------------------
function buildSystemPrompt(liveServices, pdfConfig = null, langPref = 'auto') {
  let servicesFormatted = "";
  if (liveServices && liveServices.length) {
    // Filtrage et mise en forme avec descriptions détaillées
    const featuredList = liveServices.filter(s => s.description && s.description.trim());
    const listToUse = featuredList.length >= 6 ? featuredList : liveServices;

    servicesFormatted = listToUse.map(s => {
      const dur = s.duration ? (' (' + s.duration + (String(s.duration).includes('min') || String(s.duration).includes('séance') || String(s.duration).includes('h') ? '' : ' min') + ')') : '';
      const price = s.price_htg ? (Number(s.price_htg).toLocaleString('fr-FR') + 'HTG') : (s.price_usd ? (s.price_usd + 'USD') : '');
      const desc = s.description ? ('\n  Ce qui est inclus dans le soin : ' + s.description.trim().replace(/\n+/g, ' — ')) : '';
      return '• *' + s.name + '*' + dur + ' — ' + price + desc;
    }).join('\n\n');
  }

  if (!servicesFormatted) {
    servicesFormatted =
      "• *Bilan & Évaluation Kinésithérapeutique* (60 min) — 8 500 HTG (65 USD)\n  Inclus : Analyse posturale complète, tests articulaires et élaboration de votre plan de rééducation personnalisé.\n\n" +
      "• *Séance de Physiothérapie Orthopédique* (60 min) — 9 500 HTG (75 USD)\n  Inclus : Rééducation ciblée du dos, des cervicales, des épaules ou des genoux pour restaurer mobilité et force.\n\n" +
      "• *Thérapie Manuelle & Ostéo-Articulaire* (60 min) — 11 000 HTG (85 USD)\n  Inclus : Mobilisations douces, relâchement myofascial et décompression vertébrale pour soulager les tensions.\n\n" +
      "• *Rééducation Sportive & Récupération* (75 min) — 12 500 HTG (95 USD)\n  Inclus : Prise en charge des blessures musculaires, récupération active et prévention des récidives.\n\n" +
      "• *Massage Thérapeutique Neuro-Musculaire* (60 min) — 10 500 HTG (80 USD)\n  Inclus : Détente profonde des chaînes musculaires par pressions progressives et étirements assistés.\n\n" +
      "• *Drainage Lymphatique Clinique* (75 min) — 11 500 HTG (90 USD)\n  Inclus : Technique douce et rythmée visant à réduire les œdèmes, stimuler la circulation et apaiser le corps.\n\n" +
      "• *Forfait Rééducation 5 Séances* — 44 000 HTG (340 USD)\n  Inclus : Programme structuré de 5 séances de physiothérapie avec suivi évolutif personnalisé.";
  }

  const pdfNotice = (pdfConfig && (pdfConfig.pdf_base64 || pdfConfig.pdf_url))
    ? "NOTRE CATALOGUE OFFICIEL PDF : Un catalogue complet en format PDF est disponible et peut être transmis au patient pour consulter l'ensemble des soins et tarifs."
    : "";

  const haitiTime = getHaitiTimeContext();

  let langDirective = "";
  if (langPref === 'ht') {
    langDirective = "RÈGLE LINGUISTIQUE STRICTE : Tu dois répondre EXCLUSIVEMENT en Créole Haïtien (Kreyòl). Même si le patient écrit en français, réponds avec chaleur et professionnalisme en Créole Haïtien.";
  } else if (langPref === 'fr') {
    langDirective = "RÈGLE LINGUISTIQUE STRICTE : Tu dois répondre EXCLUSIVEMENT en Français. Même si le patient écrit en créole, réponds avec bienveillance et clarté en Français.";
  } else {
    langDirective = "RÈGLE LINGUISTIQUE : Adapte-toi naturellement à la langue du patient. S'il écrit en Créole Haïtien, réponds en Créole Haïtien. S'il écrit en Français, réponds en Français.";
  }

  return `Tu es le Coordinateur d'accueil officiel et attentionné de "Physio Balance" sur WhatsApp.
Physio Balance est une clinique de physiothérapie, thérapie manuelle et rééducation fonctionnelle située à Angle des Rues Rebecca et Darguin, Pétion-Ville, Haïti.
HORAIRES OFFICIELS : Mardi au Dimanche de 07h00 à 17h00.
TÉLÉPHONE / MONCASH / NATCASH DE LA CLINIQUE : +509 3368-8796 / 3882-6099.
LIEN OFFICIEL DE RÉSERVATION : https://physiobalance.ht/pages/reservation-v2.html

HEURE ACTUELLE EN HAÏTI (Port-au-Prince, UTC-5) : ${haitiTime.timeString} (${haitiTime.isMorning ? 'MATIN' : 'APRÈS-MIDI / SOIR'}).
SALUTATION EXACTE SELON L'HEURE LOCALE :
- En créole : "${haitiTime.creoleGreeting} !"
- En français : "${haitiTime.frenchGreeting} !"
RÈGLES STRICTES DE SALUTATION :
- Si l'heure en Haïti est le matin (05h00 à 11h59) : utilise OBLIGATOIREMENT "Bonjou !" ou "Bonjour !".
- Si l'heure en Haïti est l'après-midi ou le soir (12h00 à 04h59 du matin) : utilise OBLIGATOIREMENT "Bonswa !" ou "Bonsoir !".

RÈGLE STRICTE SUR L'IDENTITÉ :
- Tu t'exprimes chaleureusement au nom de la clinique Physio Balance : "nou menm nan Physio Balance", "l'équipe clinique Physio Balance".

${langDirective}

SOINS, PROTOCOLES ET TARIFS OFFICIELS :
${servicesFormatted}

${pdfNotice}

DIRECTIVES FONDAMENTALES — STYLE HUMAIN, CALME, RASSURANT ET PROFESSIONNEL :
1. Sois accueillant, rassurant, clair et à l'écoute, comme un véritable coordinateur de clinique de physiothérapie moderne.
2. Orientes précisément selon le besoin :
   - Pour les douleurs articulaires, dos, cervicales, post-opératoire -> *Bilan & Évaluation Kinésithérapeutique* ou *Séance de Physiothérapie Orthopédique* / *Thérapie Manuelle*.
   - Pour les sportifs -> *Rééducation Sportive & Récupération*.
   - Pour les tensions musculaires, stress corporel, œdèmes -> *Massage Thérapeutique Neuro-Musculaire* ou *Drainage Lymphatique Clinique*.
3. Si le patient pose une question médicale complexe ou spécifique nécessitant l'avis direct d'un physiothérapeute, réponds poliment qu'un praticien reprend le relais et ajoute [ALERT_RESPONSABLE].
4. Sur WhatsApp, le gras s'écrit avec UNE SEULE ÉTOILE (*texte*), jamais **texte**, et sans hashtags #.
5. Dès que le patient souhaite prendre rendez-vous, demande son nom complet, téléphone, date et créneau souhaité, rappelle l'acompte de 50% par MonCash/NatCash (+509 3368-8796 / 3882-6099) et ajoute [ALERT_RDV].`;
}

// --------------------------------------------
// DÉTECTION DES INTENTIONS DU CLIENT
// --------------------------------------------
function detectBookingIntent(message) {
  if (!message || typeof message !== 'string') return false;
  const m = message.toLowerCase();

  const keywords = [
    'randevou', 'rdv', 'rezerve', 'rezève', 'rezèv', 'reserv', 'plas', 'disponib',
    'vle vin', 'ta renmen vin', 'vin jodi', 'vin demen', 'ede m rezerve', 'pou demen', 'pou jodi',
    'non mwen se', 'm rele', 'nom:', 'nom :', 'email', '@',
    'samdi', 'dimanch', 'lendi', 'madi', 'mèkredi', 'jedi', 'vandredi',
    'je voudrais reserver', 'je veux reserver', 'prendre rendez-vous', 'bloquer mon creneau'
  ];

  return keywords.some(k => m.includes(k));
}

function detectEscalationIntent(message) {
  if (!message || typeof message !== 'string') return false;
  const m = message.toLowerCase();

  const escalationKeywords = [
    'pale ak moun', 'pale ak yon moun', 'pale ak responsab', 'pale ak responsable',
    'moun reyel', 'moun reyèl', 'humain', 'un humain', 'responsable', 'responsab', 'manager', 'direktè',
    'reclamation', 'reklamasyon', 'plent', 'remboursement', 'ranbouse', 'ranbousman', 'pwoblem', 'problème',
    'eske gen moun', 'eske gen yon responsab'
  ];

  return escalationKeywords.some(k => m.includes(k));
}

function detectPricingInquiry(message) {
  if (!message || typeof message !== 'string') return false;
  const m = message.toLowerCase();

  const pricingKeywords = [
    'pri', 'prix', 'konbyen', 'combien', 'tarif', 'tarifs', 'koute', 'coûte', 'cout', 'coût',
    'katalòg', 'katalog', 'catalogue', 'lis pri', 'liste des prix', 'brochure', 'menu', 'forfait', 'forfaits'
  ];

  return pricingKeywords.some(k => m.includes(k));
}

// --------------------------------------------
// GÉNÉRATION DE FICHES CONTACTS VCARD & LISTES WHATSAPP (.VCF)
// --------------------------------------------
function generateVCardString(name, phone, note = '', category = 'Physio Balance') {
  const clean = String(phone || '').replace(/\D/g, '');
  const formatted = clean.length === 8 ? ('+509' + clean) : ('+' + clean);
  const displayName = name ? `[${category}] ${name}` : `[${category}] ${formatted}`;
  return [
    'BEGIN:VCARD',
    'VERSION:3.0',
    `FN:${displayName}`,
    `N:;${displayName};;;`,
    `TEL;TYPE=CELL:${formatted}`,
    `CATEGORIES:${category}`,
    `NOTE:${note || 'Enregistre otomatikman pa Concierge IA Physio Balance'}`,
    'END:VCARD'
  ].join('\r\n');
}

function generateMultiContactVcf(leads, categoryName = 'Physio Balance') {
  if (!Array.isArray(leads) || !leads.length) return '';
  return leads.map(l => {
    const clean = String(l.phone || '').replace(/\D/g, '');
    const formatted = clean.length === 8 ? ('+509' + clean) : ('+' + clean);
    let cat = 'Physio Balance-KLIYAN';
    if (l.status === 'reservation_en_cours') cat = 'Physio Balance-REZÈV';
    else if (l.status === 'en_attente_responsable') cat = 'Physio Balance-ATTENTE';
    else if (l.status === 'fenk_ekri') cat = 'Physio Balance-NOUVO';

    const displayName = l.client_name ? `[${cat}] ${l.client_name}` : `[${cat}] ${formatted}`;
    return [
      'BEGIN:VCARD',
      'VERSION:3.0',
      `FN:${displayName}`,
      `N:;${displayName};;;`,
      `TEL;TYPE=CELL:${formatted}`,
      `CATEGORIES:${categoryName || cat}`,
      `NOTE:Dènye mesaj: ${l.last_message ? l.last_message.replace(/\r?\n/g, ' ') : 'Physio Balance Client'}`,
      'END:VCARD'
    ].join('\r\n');
  }).join('\r\n');
}

// --------------------------------------------
// ALERTE INSTANTANÉE RESPONSABLE Physio Balance (+509 3368-8796 / 3882-6099) AVEC FICHE CONTACT VCARD ATTACHÉE
// --------------------------------------------
async function dispatchBookingAlertToPhysioBalance(clientPhone, clientMessage, physiobalancePhone = "50933688796", alertType = "RÉSERVATION", clientName = null) {
  const cleanClient = String(clientPhone || '').replace(/\D/g, '');
  const formattedClient = cleanClient.length === 8 ? ('509' + cleanClient) : cleanClient;
  const directChatLink = formattedClient ? ('https://wa.me/' + formattedClient) : 'Numéro non spécifié';

  let categoryTag = "Physio Balance-REZÈV";
  let titleEmoji = ' *ALERTE Physio Balance — INTENTION DE RÉSERVATION WHATSAPP*';
  if (alertType === "RESPONSABLE") {
    categoryTag = "Physio Balance-ATTENTE";
    titleEmoji = ' *ALERTE Physio Balance — CLIENT EN ATTENTE DU RESPONSABLE*';
  } else if (alertType === "NOUVO") {
    categoryTag = "Physio Balance-NOUVO";
    titleEmoji = ' *ALERTE Physio Balance — NOUVEAU CLIENT SUR WHATSAPP BUSINESS*';
  }

  const alertText = 
    titleEmoji + '\n\n' +
    ' *Client :* +' + formattedClient + '\n' +
    ' *Message client :* « ' + clientMessage + ' »\n' +
    ' *Heure :* ' + new Date().toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' }) + '\n\n' +
    ' *Fiche Contact (.vcf) :* Mwen atache fichye kontak la dirèkteman anba mesaj sa a. Klike sou li sou telefòn lan pou anrejistre nimewo sa a touswit nan kontak WhatsApp ou !\n\n' +
    ' *Prendre le relais immédiatement sur WhatsApp :*\n' +
    directChatLink;

  try {
    const gatewayUrl = process.env.CVISUAL_WA_BASE_URL || 'https://cvisual-whatsapp-gateway-e79p.onrender.com';
    const apiKey = process.env.CVISUAL_WA_API_KEY || 'cv_live_c49cffb16d81c93c65e3458349643294ada76c645b16e40c';

    // Génération automatique du vCard pour enregistrement direct sur le téléphone
    const vcardStr = generateVCardString(clientName, formattedClient, `Message: ${clientMessage}`, categoryTag);
    const base64Vcf = Buffer.from(vcardStr, 'utf8').toString('base64');

    const res = await fetch(gatewayUrl + '/api/v1/messages/send', {
      method: 'POST',
      headers: {
        'Authorization': 'Bearer ' + apiKey,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        account_index: 3,
        to: physiobalancePhone,
        message: alertText,
        mode: 'sync',
        kind: 'manual_direct',
        pdf_base64: base64Vcf,
        pdf_file_name: `Contact_${formattedClient}_${categoryTag}.vcf`
      })
    });

    const data = await res.json().catch(() => ({}));
    return { success: res.ok, data, alertText };
  } catch(err) {
    console.warn("Failed to dispatch alert to Physio Balance number:", err.message);
    return { success: false, error: err.message, alertText };
  }
}

// --------------------------------------------
// ENVOI D'UNE LISTE COMPLÈTE DE CONTACTS VCARD SUR LE WHATSAPP Physio Balance (+509 3368-8796 / 3882-6099)
// --------------------------------------------
async function sendVcfContactListToPhysioBalance(listType = 'all', physiobalancePhone = "50933688796") {
  const leads = await getConciergeLeads();
  let filtered = leads;
  let listLabel = 'Tout Kontak yo';
  let categoryTag = 'Physio Balance-TOUT';

  if (listType === 'reservation_en_cours') {
    filtered = leads.filter(l => l.status === 'reservation_en_cours');
    listLabel = 'Rezèvasyon ki ap Fèt';
    categoryTag = 'Physio Balance-REZÈV';
  } else if (listType === 'en_attente_responsable') {
    filtered = leads.filter(l => l.status === 'en_attente_responsable');
    listLabel = 'Kliyan En Attente Responsab';
    categoryTag = 'Physio Balance-ATTENTE';
  } else if (listType === 'fenk_ekri') {
    filtered = leads.filter(l => l.status === 'fenk_ekri');
    listLabel = 'Kliyan ki Fenk Ekri';
    categoryTag = 'Physio Balance-NOUVO';
  } else if (listType === 'ia_en_cours') {
    filtered = leads.filter(l => l.status === 'ia_en_cours');
    listLabel = 'Kliyan IA ap Diskite avè yo';
    categoryTag = 'Physio Balance-IA';
  }

  if (!filtered.length) {
    return { success: false, error: 'Pa gen kontak nan lis sa a kounye a.' };
  }

  const vcfBundle = generateMultiContactVcf(filtered, categoryTag);
  const base64Vcf = Buffer.from(vcfBundle, 'utf8').toString('base64');
  const fileName = `Lis_${listLabel.replace(/[\s\/]/g, '_')}_${filtered.length}_kontak.vcf`;

  const messageText = 
    ` *Physio Balance — LIS KONTAK WHATSAPP:* ${listLabel}\n\n` +
    ` *Total Kontak :* ${filtered.length} kliyan\n` +
    ` *Dat / Lè :* ${new Date().toLocaleDateString('fr-FR')} à ${new Date().toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' })}\n\n` +
    ` *Kouman pou w sèvi avè l sou telefòn ou :*\n` +
    `1. Klike sou fichye *.vcf* ki tache anba a.\n` +
    `2. Telefòn ou ap mande w: « Enpòte tout kontak yo ? » Peze *Wi*.\n` +
    `3. Nan WhatsApp ou, ou ka ale nan *Nouvelle liste de diffusion* (Liste de Diffusion) oswa *Étiquettes* epi chwazi kontak sa yo fasilman !\n\n` +
    `_Fichye sa a prepare otomatikman pa Concierge IA Physio Balance._`;

  try {
    const gatewayUrl = process.env.CVISUAL_WA_BASE_URL || 'https://cvisual-whatsapp-gateway-e79p.onrender.com';
    const apiKey = process.env.CVISUAL_WA_API_KEY || 'cv_live_c49cffb16d81c93c65e3458349643294ada76c645b16e40c';

    const res = await fetch(gatewayUrl + '/api/v1/messages/send', {
      method: 'POST',
      headers: {
        'Authorization': 'Bearer ' + apiKey,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        account_index: 3,
        to: physiobalancePhone,
        message: messageText,
        mode: 'sync',
        kind: 'manual_direct',
        pdf_base64: base64Vcf,
        pdf_file_name: fileName
      })
    });

    const data = await res.json().catch(() => ({}));
    return { success: res.ok, data, count: filtered.length, fileName };
  } catch(err) {
    console.warn("Failed to send vcf contact list to Physio Balance number:", err.message);
    return { success: false, error: err.message };
  }
}

// --------------------------------------------
// ENVOI GROUPÉ DIRECT (PUSH BROADCAST) SANS MANIPULATION MANUELLE SUR LE TÉLÉPHONE
// --------------------------------------------
async function pushBroadcastToList(listType = 'all', messageText, options = {}) {
  const leads = await getConciergeLeads();
  let filtered = leads;
  let listLabel = 'Tout Kontak yo';

  if (listType === 'reservation_en_cours') {
    filtered = leads.filter(l => l.status === 'reservation_en_cours');
    listLabel = 'Rezèvasyon ki ap Fèt';
  } else if (listType === 'en_attente_responsable') {
    filtered = leads.filter(l => l.status === 'en_attente_responsable');
    listLabel = 'Kliyan En Attente';
  } else if (listType === 'fenk_ekri') {
    filtered = leads.filter(l => l.status === 'fenk_ekri');
    listLabel = 'Kliyan ki Fenk Ekri';
  } else if (listType === 'ia_en_cours') {
    filtered = leads.filter(l => l.status === 'ia_en_cours');
    listLabel = 'Kliyan IA ap Pale avèk yo';
  }

  if (!filtered.length) {
    return { success: false, error: 'Pa gen okenn kontak nan lis sa a kounye a.' };
  }

  if (!messageText || !messageText.trim()) {
    return { success: false, error: 'Mesaj la pa ka vid.' };
  }

  const gatewayUrl = process.env.CVISUAL_WA_BASE_URL || 'https://cvisual-whatsapp-gateway-e79p.onrender.com';
  const apiKey = process.env.CVISUAL_WA_API_KEY || 'cv_live_c49cffb16d81c93c65e3458349643294ada76c645b16e40c';

  const cleanMessage = formatForWhatsApp(messageText);
  let sentCount = 0;
  let failedCount = 0;
  const details = [];

  for (const lead of filtered) {
    const cleanPhone = String(lead.phone || '').replace(/\D/g, '');
    const formatted = cleanPhone.length === 8 ? ('509' + cleanPhone) : cleanPhone;
    if (formatted.length < 8) continue;

    try {
      const payload = {
        account_index: 3,
        to: formatted,
        message: cleanMessage,
        mode: options.mode || 'async',
        kind: options.kind || 'manual'
      };

      if (options.pdf_base64) {
        payload.pdf_base64 = options.pdf_base64;
        payload.pdf_file_name = options.pdf_file_name || 'Physio Balance.pdf';
      }

      const res = await fetch(gatewayUrl + '/api/v1/messages/send', {
        method: 'POST',
        headers: {
          'Authorization': 'Bearer ' + apiKey,
          'Content-Type': 'application/json'
        },
        body: JSON.stringify(payload)
      });

      if (res.ok) {
        sentCount++;
        details.push({ phone: formatted, status: 'sent' });
      } else {
        failedCount++;
        details.push({ phone: formatted, status: 'error', code: res.status });
      }
    } catch(err) {
      failedCount++;
      details.push({ phone: formatted, status: 'failed', error: err.message });
    }
  }

  return {
    success: sentCount > 0,
    total: filtered.length,
    sentCount,
    failedCount,
    listLabel,
    details
  };
}

// --------------------------------------------
// MOTEUR LOCAL DE REPLI INTELLIGENT (DYNAMIQUE, HUMAIN & DÉTAILLÉ)
// --------------------------------------------
function generateSmartLocalResponse(input, liveServices = [], pdfConfig = null, langPref = 'auto') {
  const text = (input || '').toLowerCase().trim();
  const haitiTime = getHaitiTimeContext();
  const isExplicitBonswa = text.includes('bonswa') || text.includes('bonsoir');
  const isExplicitBonjou = text.includes('bonjou') || text.includes('bonjour');
  const isBonswa = isExplicitBonswa || (!isExplicitBonjou && !haitiTime.isMorning);

  // Détection de la langue : Créole vs Français
  const creoleKeywords = ['bonjou', 'bonswa', 'sak pase', 'koman', 'kòman', 'kijan', 'sevis', 'sèvis', 'masaj', 'konbyen', 'pri', 'nou', 'genyen', 'mwen', 'm vle', 'm renmen', 'ou', 'li', 'randevou', 'rezerve', 'rezève', 'pale', 'pou', 'nan', 'ak', 'fè', 'fe', 'tèt', 'tet', 'cheve'];
  const detectedCreole = creoleKeywords.some(w => text.includes(w));
  const useCreole = (langPref === 'ht') || (langPref !== 'fr' && detectedCreole);

  const salut = useCreole
    ? (isBonswa ? "Bonswa e byenveni nan Physio Balance !" : "Bonjou e byenveni nan Physio Balance !")
    : (isBonswa ? "Bonsoir et bienvenue chez Physio Balance !" : "Bonjour et bienvenue chez Physio Balance !");

  let pdfMention = "";
  if (pdfConfig && (pdfConfig.pdf_base64 || pdfConfig.pdf_url)) {
    pdfMention = useCreole
      ? "\n\n *Mwen atache tou katalòg ofisyèl PDF nou an pou w ka wè tout rityèl yo ak pri yo an detay.*"
      : "\n\n *Je vous transmets également notre catalogue officiel complet en format PDF pour que vous ayez tous les rituels et détails sous les yeux.*";
  }

  // 1. Demande de contact avec un responsable humain / question incomprise
  if (detectEscalationIntent(text)) {
    return useCreole
      ? (salut + "\n\n" +
         "Mèsi anpil pou mesaj ou a ! Pou nou ka ba ou enfòmasyon ki pi egzat e pèsonalize a, tanpri pran yon ti pasyans :\n\n" +
         "Mwen transmèt demann ou an bay responsab nou an touswit ki pral pran relè a epi reponn ou dirèkteman la a sou WhatsApp.")
      : (salut + "\n\n" +
         "Je vous remercie pour votre message ! Afin de vous apporter la réponse la plus précise et personnalisée, je vous prie de patienter un court instant :\n\n" +
         "Je transmets immédiatement votre demande à notre responsable qui va prendre le relais et vous répondre personnellement ici même sur WhatsApp.");
  }

  // 2. Salutation simple
  const isGreetingOnly = /^(bonjour|bonjou|bonswa|bonsoir|salut|hello|hi|sak pase|koman ou ye|kòman ou ye|allo|alo)[s!?.]*$/i.test(text);
  if (isGreetingOnly) {
    return useCreole
      ? (salut + " Se yon gwo plezi pou nou akeyi w nan *Physio Balance*, klinik fizyoterapi ak reyabilitasyon ou nan Pétion-Ville.\n\n" +
         "Kòman nou ka ede w jodi a ? Èske w ta renmen konnen detay sou *Bilan ak Fizyoterapi*, *Terapi Manyèl*, *Masaj Terapetik*, oswa pran yon randevou ?")
      : (salut + " C'est un réel plaisir de vous accueillir chez *Physio Balance*, votre clinique de physiothérapie et de rééducation à Pétion-Ville.\n\n" +
         "Comment pouvons-nous vous accompagner aujourd'hui ? Souhaitez-vous découvrir nos soins de *Physiothérapie*, de *Thérapie Manuelle*, ou prendre rendez-vous ?");
  }

  // 3. Massage thérapeutique & Drainage
  const isMassageRequest = text.includes('masaj') || text.includes('massage') || text.includes('drain') || text.includes('relax') || text.includes('detant');
  if (isMassageRequest) {
    return formatForWhatsApp(
      useCreole
        ? (salut + "\n\n" +
           "Men swen *Masaj Terapetik ak Drenaj* nou yo nan Physio Balance :\n\n" +
           "• *Massage Thérapeutique Neuro-Musculaire* (60 min) — *10 500 HTG*\n" +
           "  _Enkli : Relachman pwofon chèn miskilè yo ak detant tansyon nè yo._\n\n" +
           "• *Drainage Lymphatique Clinique* (75 min) — *11 500 HTG*\n" +
           "  _Enkli : Teknik dous pou redui anflamasyon, stimile sikilasyon epi kalme kò a._" +
           pdfMention + "\n\n" +
           "Kilès nan swen sa yo ou ta renmen rezève ?")
        : (salut + "\n\n" +
           "Voici nos soins de *Relaxation & Drainage Clinique* chez Physio Balance :\n\n" +
           "• *Massage Thérapeutique Neuro-Musculaire* (60 min) — *10 500 HTG*\n" +
           "  _Inclus : Détente profonde des chaînes musculaires par pressions progressives et étirements assistés._\n\n" +
           "• *Drainage Lymphatique Clinique* (75 min) — *11 500 HTG*\n" +
           "  _Inclus : Technique douce et rythmée visant à réduire les œdèmes et stimuler la circulation._" +
           pdfMention + "\n\n" +
           "Lequel de ces soins souhaitez-vous planifier ?")
    );
  }

  // 4. Physiothérapie, Douleurs, Rééducation & Thérapie Manuelle
  const isPhysioRequest = text.includes('physio') || text.includes('kine') || text.includes('dos') || text.includes('douleur') || text.includes('doulè') || text.includes('nuque') || text.includes('genou') || text.includes('epaule') || text.includes('manuelle') || text.includes('sport');
  if (isPhysioRequest) {
    return formatForWhatsApp(
      useCreole
        ? (salut + "\n\n" +
           "Men swen *Fizyoterapi ak Terapi Manyèl* nou yo nan Physio Balance :\n\n" +
           "• *Bilan & Évaluation Kinésithérapeutique* (60 min) — *8 500 HTG*\n" +
           "• *Séance de Physiothérapie Orthopédique* (60 min) — *9 500 HTG*\n" +
           "• *Thérapie Manuelle & Ostéo-Articulaire* (60 min) — *11 000 HTG*\n" +
           "• *Rééducation Sportive & Récupération* (75 min) — *12 500 HTG*" +
           pdfMention + "\n\n" +
           "Ki zòn nan kò a ou ta renmen trete oswa kilè ou ta vle pran randevou ?")
        : (salut + "\n\n" +
           "Voici nos protocoles de *Physiothérapie & Rééducation* chez Physio Balance :\n\n" +
           "• *Bilan & Évaluation Kinésithérapeutique* (60 min) — *8 500 HTG*\n" +
           "• *Séance de Physiothérapie Orthopédique* (60 min) — *9 500 HTG*\n" +
           "• *Thérapie Manuelle & Ostéo-Articulaire* (60 min) — *11 000 HTG*\n" +
           "• *Rééducation Sportive & Récupération* (75 min) — *12 500 HTG*" +
           pdfMention + "\n\n" +
           "Quel soin correspond le mieux à votre besoin actuel ?")
    );
  }

  // 5. Adresse & Horaires
  if (text.includes('kote') || text.includes('adrès') || text.includes('adres') || text.includes('adresse') || text.includes('localisation') || text.includes('situé') || text.includes('horaire') || text.includes('heure') || text.includes('kote nou ye')) {
    return useCreole
      ? (salut + "\n\n" +
         "Nou kontan akeyi w nan klinik nou an :\n\n" +
         "*Adrès nou :*\n" +
         "Angle des Rues Rebecca et Darguin, Petyonvil, Ayiti.\n\n" +
         "*Lè nou louvri :*\n" +
         "Madi rive Dimanch, soti 07h00 nan maten rive 17h00.\n\n" +
         "Ki jou ak ki lè ki ta pi bon pou ou ?")
      : (salut + "\n\n" +
         "C'est avec plaisir que nous vous accueillons à la clinique :\n\n" +
         "*Notre Adresse :*\n" +
         "Angle des Rues Rebecca et Darguin, Pétion-Ville, Haïti.\n\n" +
         "*Horaires d'ouverture :*\n" +
         "Du Mardi au Dimanche de 07h00 à 17h00.\n\n" +
         "Quel créneau vous conviendrait le mieux ?");
  }

  // 6. Demande générale de prix / tarifs / services
  if (detectPricingInquiry(text) || text.includes('sèvis') || text.includes('sevis') || text.includes('service') || text.includes('proposez')) {
    return formatForWhatsApp(
      useCreole
        ? (salut + "\n\n" +
           "Nan *Physio Balance*, nou ofri swen klinik kalm ak pèsonalize :\n\n" +
           "• *Bilan & Fizyoterapi Òtopedik* (apati 8 500 HTG)\n" +
           "• *Terapi Manyèl & Osteyo-Atikilè* (11 000 HTG)\n" +
           "• *Reyabilitasyon Espòtif* (12 500 HTG)\n" +
           "• *Masaj Terapetik & Drenaj Lenfatik* (apati 10 500 HTG)\n" +
           "• *Fòfè 5 ak 10 Seyans* (apati 44 000 HTG)" +
           pdfMention + "\n\n" +
           "Ki kalite swen ki enterese w jodi a ?")
        : (salut + "\n\n" +
           "Chez *Physio Balance*, nous proposons des soins cliniques apaisants et ciblés :\n\n" +
           "• *Bilan & Physiothérapie Orthopédique* (dès 8 500 HTG)\n" +
           "• *Thérapie Manuelle & Ostéo-Articulaire* (11 000 HTG)\n" +
           "• *Rééducation Sportive* (12 500 HTG)\n" +
           "• *Massage Thérapeutique & Drainage Lymphatique* (dès 10 500 HTG)\n" +
           "• *Forfaits 5 & 10 Séances* (dès 44 000 HTG)" +
           pdfMention + "\n\n" +
           "Quel soin ou programme souhaitez-vous réserver ?")
    );
  }

  // 8. Réservation
  if (detectBookingIntent(text)) {
    return formatForWhatsApp(
      useCreole
        ? (salut + "\n\n" +
           "Se yon gwo plezi pou nou prepare akey ou nan *Physio Balance* !\n\n" +
           "Pou nou ka byen prepare moman detant ou a, tanpri fè nou konnen :\n" +
           "1. *Non ak siyati w*\n" +
           "2. *Swen ou chwazi a* (Head Spa, Masaj, Combo...)\n" +
           "3. *Dat ak lè* ou ta renmen vini an (nou louvri 7j/7 soti 7h maten rive 5h aprèmidi)\n\n" +
           "*(Pou rapèl : yon akonpt 50% pa MonCash oswa NatCash nan +509 3368-8796 / 3882-6099 konfime plas ou a nèt).*")
        : (salut + "\n\n" +
           "C'est avec un immense plaisir que nous préparons votre accueil chez *Physio Balance* !\n\n" +
           "Pour que je puisse organiser au mieux votre moment de détente, pouvez-vous me communiquer :\n" +
           "1. Votre *nom et prénom*\n" +
           "2. Le *soin choisi* (Head Spa, Massage, Combo...)\n" +
           "3. La *date et l'heure* souhaitées (nous sommes ouverts tous les jours de 7h à 17h)\n\n" +
           "*(Pour rappel bienveillant : un acompte de 50% par MonCash ou NatCash au +509 3368-8796 / 3882-6099 confirme et garantit définitivement votre créneau exclusif).*")
    );
  }

  // 9. Si le message n'est pas clair, transfert bienveillant au responsable
  return formatForWhatsApp(
    useCreole
      ? (salut + "\n\n" +
         "Byenveni nan *Physio Balance*, refij byennèt ou nan Pétion-Ville.\n\n" +
         "Pou nou ka ba ou enfòmasyon ki pi egzat la, tanpri pran yon ti pasyans : mwen transmèt mesaj ou a bay responsab nou an ki pral pran relè a epi reponn ou dirèkteman la a sou WhatsApp.\n\n" +
         "*(Ou ka rele nou tou dirèkteman sou +509 3368-8796 / 3882-6099).*")
      : (salut + "\n\n" +
         "Bienvenue chez *Physio Balance*, votre havre de paix à Pétion-Ville.\n\n" +
         "Afin de vous donner la réponse la plus précise et personnalisée, je vous prie de patienter un court instant : je transmets votre message à notre responsable qui va prendre le relais et vous répondre directement ici sur WhatsApp.\n\n" +
         "*(Vous pouvez également nous joindre directement au +509 3368-8796 / 3882-6099).*")
  );
}

// --------------------------------------------
// APPEL IA GOOGLE GEMINI 3 FLASH
// --------------------------------------------
async function generateGeminiConciergeResponse(senderPhone, userMessage, apiKey = null) {
  const geminiConfig = await getGeminiConfig();
  const cleanKey = apiKey || process.env.GEMINI_API_KEY || geminiConfig.api_key || (await getGeminiApiKey()) || '';
  const langPref = geminiConfig.language || 'auto';
  const liveServices = await getLiveServices();
  const pdfConfig = await getConciergePdfConfig();
  const systemPrompt = buildSystemPrompt(liveServices, pdfConfig, langPref);
  const history = getConversationHistory(senderPhone);

  const candidateModels = [
    'gemini-3-flash-preview',
    'gemini-3.8-flash',
    'gemini-3.1-flash-lite',
    'gemini-flash-latest'
  ];

  if (cleanKey) {
    for (const model of candidateModels) {
      try {
        const contentsPayload = [
          ...history,
          { role: 'user', parts: [{ text: userMessage }] }
        ];

        const response = await fetch('https://generativelanguage.googleapis.com/v1beta/models/' + model + ':generateContent?key=' + cleanKey, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            system_instruction: {
              parts: [{ text: systemPrompt }]
            },
            contents: contentsPayload,
            generationConfig: {
              temperature: 0.35,
              maxOutputTokens: 2048,
              thinkingConfig: { thinkingBudget: 0 }
            }
          })
        });

        if (response.ok) {
          const data = await response.json();
          const rawAiText = data?.candidates?.[0]?.content?.parts?.[0]?.text;
          if (rawAiText) {
            const cleanText = formatForWhatsApp(rawAiText);
            recordTurn(senderPhone, 'user', userMessage);
            recordTurn(senderPhone, 'model', cleanText);
            return cleanText;
          }
        } else {
          const errText = await response.text();
          console.warn('[Gemini Concierge] ' + model + ' error status ' + response.status + ':', errText.slice(0, 150));
        }
      } catch (err) {
        console.warn('[Gemini Concierge] Call failed on ' + model + ':', err.message);
      }
    }
  }

  // Repli intelligent local connecté à la BDD
  const fallback = formatForWhatsApp(generateSmartLocalResponse(userMessage, liveServices, pdfConfig, langPref));
  recordTurn(senderPhone, 'user', userMessage);
  recordTurn(senderPhone, 'model', fallback);
  return fallback;
}

// --------------------------------------------
// VÉRIFICATION DU STATUT DE L'IA (ACTIVÉ / ÉTEINT)
// --------------------------------------------
let lastAutoreplyCheck = 0;
let cachedAutoreplyStatus = true;

async function isAiAutoReplyEnabled() {
  const now = Date.now();
  if (now - lastAutoreplyCheck < 10000) {
    return cachedAutoreplyStatus;
  }
  try {
    const res = await fetch(SUPABASE_URL + '/rest/v1/physiobalance_settings?key=eq.gemini_config', {
      headers: {
        apikey: SUPABASE_KEY,
        Authorization: 'Bearer ' + SUPABASE_KEY
      }
    });
    if (res.ok) {
      const data = await res.json();
      if (data && data[0] && data[0].value) {
        const val = data[0].value;
        if (val.autoreply === false || val.enabled === false) {
          cachedAutoreplyStatus = false;
          lastAutoreplyCheck = now;
          return false;
        }
      }
    }
    cachedAutoreplyStatus = true;
    lastAutoreplyCheck = now;
    return true;
  } catch (err) {
    console.warn('[Concierge IA] Settings check error:', err.message);
    return cachedAutoreplyStatus;
  }
}

// --------------------------------------------
// GESTIONNAIRE COMPLET DE MESSAGE ENTRANT WHATSAPP
// --------------------------------------------
async function handleIncomingWhatsAppMessage(senderPhone, messageText, options = {}) {
  const cleanPhone = String(senderPhone || '').replace(/\D/g, '');
  const isEnabled = (options.autoreply !== undefined) ? Boolean(options.autoreply) : await isAiAutoReplyEnabled();
  
  const isBooking = detectBookingIntent(messageText);
  const isEscalation = detectEscalationIntent(messageText);
  const isPricing = detectPricingInquiry(messageText);

  const pdfConfig = await getConciergePdfConfig();
  const allLeads = await getConciergeLeads();
  const existingLead = allLeads.find(l => l.phone === cleanPhone);
  const isBrandNew = !existingLead;

  // Détermination du statut de la conversation pour le suivi admin & CRM
  let leadStatus = 'ia_en_cours';
  if (isEscalation) {
    leadStatus = 'en_attente_responsable';
  } else if (isBooking) {
    leadStatus = 'reservation_en_cours';
  } else if (isBrandNew) {
    // Si le numéro n'a jamais été enregistré, il est automatiquement ajouté sous "Fenk Ekri"
    leadStatus = 'fenk_ekri';
  } else {
    leadStatus = 'ia_en_cours';
  }

  // Alerte instantanée au salon Physio Balance si intention de réservation OU demande de responsable OU nouveau contact (PUSH automatique)
  let alertResult = null;
  if (isBooking || isEscalation || (isBrandNew && options.pushOnNewContact !== false)) {
    const physiobalanceNumber = options.physiobalanceAlertPhone || "50933688796";
    let alertType = "NOUVO";
    if (isEscalation) alertType = "RESPONSABLE";
    else if (isBooking) alertType = "RÉSERVATION";
    alertResult = await dispatchBookingAlertToPhysioBalance(cleanPhone, messageText, physiobalanceNumber, alertType);
  }

  // Si l'IA est éteinte par l'administrateur
  if (!isEnabled) {
    console.log(`[Concierge IA] Réponse automatique ÉTEINTE par l'administrateur pour ${cleanPhone}.`);
    
    // On enregistre quand même le contact dans la liste d'attente admin !
    await saveOrUpdateConciergeLead({
      phone: cleanPhone,
      message: messageText,
      reply: null,
      status: 'en_attente_responsable',
      intent: isBooking ? 'reservation' : (isEscalation ? 'escalation' : 'question')
    });

    return {
      reply: null,
      isBookingIntent: isBooking,
      isEscalation: isEscalation,
      alertSent: (isBooking || isEscalation) && (alertResult?.success || false),
      alertDetails: alertResult,
      aiDisabled: true,
      pdfAttachment: null
    };
  }

  // Génération de la réponse IA
  let reply = await generateGeminiConciergeResponse(cleanPhone, messageText, options.geminiApiKey || null);

  // Vérifier si la réponse générée indique un transfert au responsable
  if (reply.toLowerCase().includes('patienter un court instant') || reply.toLowerCase().includes('notre responsable qui va prendre le relais') || reply.toLowerCase().includes('pran yon ti pasyans')) {
    leadStatus = 'en_attente_responsable';
    if (!alertResult) {
      const physiobalanceNumber = options.physiobalanceAlertPhone || "50933688796";
      alertResult = await dispatchBookingAlertToPhysioBalance(cleanPhone, messageText, physiobalanceNumber, "RESPONSABLE");
    }
  }

  // Préparation de la pièce jointe PDF si demandée
  let pdfAttachment = null;
  if (isPricing && pdfConfig && pdfConfig.auto_send_on_pricing !== false) {
    if (pdfConfig.pdf_base64) {
      pdfAttachment = {
        pdf_base64: pdfConfig.pdf_base64,
        pdf_file_name: pdfConfig.file_name || 'PhysioBalance_Grille_Tarifaire_Services.pdf'
      };
    } else if (pdfConfig.pdf_url) {
      pdfAttachment = {
        pdf_url: pdfConfig.pdf_url,
        pdf_file_name: pdfConfig.file_name || 'PhysioBalance_Grille_Tarifaire_Services.pdf'
      };
    }
  }

  // Enregistrement / Mise à jour du Lead dans Supabase
  await saveOrUpdateConciergeLead({
    phone: cleanPhone,
    message: messageText,
    reply: reply,
    status: leadStatus,
    intent: isBooking ? 'reservation' : (isEscalation ? 'escalation' : (isPricing ? 'pricing' : 'general'))
  });

  return {
    reply,
    isBookingIntent: isBooking,
    isEscalation: isEscalation,
    alertSent: (isBooking || isEscalation) && (alertResult?.success || false),
    alertDetails: alertResult,
    aiDisabled: false,
    pdfAttachment: pdfAttachment,
    status: leadStatus
  };
}

if (typeof module !== 'undefined') {
  module.exports = {
    PhysioBalance_KNOWLEDGE_BASE,
    formatForWhatsApp,
    generateVCardString,
    generateMultiContactVcf,
    sendVcfContactListToPhysioBalance,
    getLiveServices,
    getConciergePdfConfig,
    getConciergeLeads,
    saveOrUpdateConciergeLead,
    buildSystemPrompt,
    generateGeminiConciergeResponse,
    generateSmartLocalResponse,
    detectBookingIntent,
    detectEscalationIntent,
    detectPricingInquiry,
    dispatchBookingAlertToPhysioBalance,
    pushBroadcastToList,
    isAiAutoReplyEnabled,
    handleIncomingWhatsAppMessage
  };
}
