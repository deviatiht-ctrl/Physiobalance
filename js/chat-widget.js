/**
 * Physio Balance — Assistant Clinique & Prise de Rendez-vous
 * Fonctionne pour tous les visiteurs et patients connectés
 */

import { getSupabase } from './main.js?v=6.0.0';

let supabase = getSupabase();
let currentUser = null;
let isInitialized = false;

const PHYSIOBALANCE_INFO = {
  address: "Angle des Rues Rebecca et Darguin, Pétion-Ville, Haïti",
  phone: "+509 3368-8796 / 3882-6099",
  whatsappUrl: "https://wa.me/50933688796?text=Bonjour%20Physio%20Balance%2C%20je%20souhaite%20des%20renseignements%20sur%20une%20s%C3%A9ance%20de%20physioth%C3%A9rapie",
  hours: "Du Mardi au Dimanche de 07h00 à 17h00 (sur rendez-vous)",
  services: [
    { name: "Bilan & Évaluation Kinésithérapeutique", price: "8 500 HTG (65 USD)", duration: "60 min", desc: "Analyse posturale complète, tests articulaires et plan de rééducation sur mesure." },
    { name: "Séance de Physiothérapie Orthopédique", price: "9 500 HTG (75 USD)", duration: "60 min", desc: "Rééducation ciblée du dos, des cervicales, épaules, genoux ou post-opératoire." },
    { name: "Thérapie Manuelle & Ostéo-Articulaire", price: "11 000 HTG (85 USD)", duration: "60 min", desc: "Mobilisations douces, relâchement myofascial et décompression vertébrale." },
    { name: "Rééducation Sportive & Récupération", price: "12 500 HTG (95 USD)", duration: "75 min", desc: "Prise en charge des blessures musculaires, récupération active et prévention." },
    { name: "Massage Thérapeutique Neuro-Musculaire", price: "10 500 HTG (80 USD)", duration: "60 min", desc: "Détente profonde des chaînes musculaires et apaisement des tensions nerveuses." },
    { name: "Drainage Lymphatique Clinique", price: "11 500 HTG (90 USD)", duration: "75 min", desc: "Technique douce visant à réduire les œdèmes et stimuler la circulation." },
    { name: "Forfait Rééducation 5 Séances", price: "44 000 HTG (340 USD)", duration: "5 séances", desc: "Programme structuré de 5 séances avec suivi évolutif personnalisé." }
  ]
};

async function waitForSupabase() {
  let attempts = 0;
  while (!supabase && attempts < 25) {
    await new Promise(r => setTimeout(r, 100));
    supabase = getSupabase() || window.physioBalanceSupabase;
    attempts++;
  }
  return supabase || null;
}

export function initChatWidget() {
  const chatBubble = document.getElementById('chat-bubble');
  const chatWindow = document.getElementById('chat-window');
  const chatClose = document.getElementById('chat-close');
  const chatSend = document.getElementById('chat-send');
  const chatInput = document.getElementById('chat-input');

  if (!chatBubble || !chatWindow) return;
  if (chatBubble._hasChatInit) return;
  chatBubble._hasChatInit = true;

  chatWindow.classList.remove('open');
  chatWindow.style.display = 'none';
  chatBubble.style.display = 'flex';

  let outsideClickListener = null;

  function closeChat() {
    chatWindow.classList.remove('open');
    chatWindow.style.display = 'none';
    chatBubble.style.display = 'flex';
    if (outsideClickListener) {
      document.removeEventListener('click', outsideClickListener);
      outsideClickListener = null;
    }
  }

  async function openChat() {
    chatWindow.classList.add('open');
    chatWindow.style.display = 'flex';
    chatBubble.style.display = 'none';
    await startAssistant();

    setTimeout(() => {
      if (!outsideClickListener) {
        outsideClickListener = (event) => {
          if (!chatWindow.contains(event.target) && !chatBubble.contains(event.target)) {
            closeChat();
          }
        };
        document.addEventListener('click', outsideClickListener);
      }
    }, 150);
  }

  chatBubble.addEventListener('click', (e) => {
    e.preventDefault();
    e.stopPropagation();
    if (chatWindow.classList.contains('open')) closeChat();
    else openChat();
  });

  if (chatClose) {
    chatClose.addEventListener('click', (e) => {
      e.preventDefault();
      e.stopPropagation();
      closeChat();
    });
  }

  if (chatSend && chatInput) {
    chatSend.addEventListener('click', handleUserSend);
    chatInput.addEventListener('keypress', (e) => {
      if (e.key === 'Enter') handleUserSend();
    });
  }

  window.ChatWidget = { open: openChat, close: closeChat };
}

async function startAssistant() {
  const messagesContainer = document.getElementById('chat-messages');
  if (!messagesContainer) return;

  if (isInitialized && messagesContainer.children.length > 0) return;
  isInitialized = true;

  const sb = await waitForSupabase();
  if (sb) {
    try {
      const { data: { session } } = await sb.auth.getSession();
      if (session) currentUser = session.user;
    } catch (e) {}
  }

  const greeting = currentUser
    ? `Bonjour <strong>${escapeHtml(currentUser.user_metadata?.full_name || currentUser.email)}</strong>. Ravi de vous accueillir chez Physio Balance. Comment pouvons-nous accompagner votre récupération aujourd'hui ?`
    : `Bonjour et bienvenue chez <strong>Physio Balance</strong>. Je suis votre assistant clinique. Comment puis-je vous orienter pour votre bilan ou votre séance de physiothérapie ?`;

  messagesContainer.innerHTML = '';
  addAssistantMessage(greeting, true);
}

function addAssistantMessage(text, showSuggestions = false) {
  const messagesContainer = document.getElementById('chat-messages');
  if (!messagesContainer) return;

  const msgEl = document.createElement('div');
  msgEl.className = 'chat-message received';
  const now = new Date().toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' });

  let suggestionsHtml = '';
  if (showSuggestions) {
    suggestionsHtml = `
      <div class="chat-quick-suggestions">
        <button class="chat-suggestion-btn" data-action="services">
          <i data-lucide="activity"></i>
          <span>Soins &amp; Tarifs</span>
        </button>
        <button class="chat-suggestion-btn" data-action="booking">
          <i data-lucide="calendar"></i>
          <span>Prendre Rendez-vous</span>
        </button>
        <button class="chat-suggestion-btn" data-action="location">
          <i data-lucide="map-pin"></i>
          <span>Adresse &amp; Horaires</span>
        </button>
        <button class="chat-suggestion-btn" data-action="whatsapp">
          <i data-lucide="phone"></i>
          <span>WhatsApp (+509 3368-8796 / 3882-6099)</span>
        </button>
      </div>
    `;
  }

  msgEl.innerHTML = `
    <div class="message-content">
      <p>${text}</p>
      ${suggestionsHtml}
      <span class="message-time">${now}</span>
    </div>
  `;

  messagesContainer.appendChild(msgEl);
  scrollToBottom();

  if (showSuggestions) {
    msgEl.querySelectorAll('.chat-suggestion-btn').forEach(btn => {
      btn.addEventListener('click', () => handleSuggestionClick(btn.dataset.action));
    });
  }

  if (window.lucide) lucide.createIcons();
}

function addUserMessage(text) {
  const messagesContainer = document.getElementById('chat-messages');
  if (!messagesContainer) return;

  const msgEl = document.createElement('div');
  msgEl.className = 'chat-message sent';
  const now = new Date().toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' });

  msgEl.innerHTML = `
    <div class="message-content">
      <p>${escapeHtml(text)}</p>
      <span class="message-time">${now}</span>
    </div>
  `;

  messagesContainer.appendChild(msgEl);
  scrollToBottom();
}

function getPagesPrefix() {
  return window.location.pathname.includes('/pages/') ? './' : './pages/';
}

function handleSuggestionClick(action) {
  const p = getPagesPrefix();
  switch (action) {
    case 'services':
      addUserMessage("Quels sont vos soins et tarifs ?");
      setTimeout(() => {
        let resp = "<strong>Voici nos protocoles de physiothérapie chez Physio Balance :</strong><br><br>";
        PHYSIOBALANCE_INFO.services.forEach(s => {
          resp += `• <strong>${s.name}</strong> (${s.duration}) — <strong>${s.price}</strong><br><small style="color:#52637A;display:block;margin-bottom:0.4rem;">${s.desc}</small>`;
        });
        resp += `<br><a href="${p}services.html" class="pb-btn pb-btn-primary" style="display:inline-flex;padding:.45rem 1.1rem;font-size:.78rem;margin-top:.4rem;text-decoration:none;">Réserver une séance</a>`;
        addAssistantMessage(resp, false);
      }, 350);
      break;

    case 'booking':
      addUserMessage("Comment prendre rendez-vous ?");
      setTimeout(() => {
        const resp = `<strong>Prendre rendez-vous est simple et rapide :</strong><br><br>
        1. Choisissez votre séance ou bilan.<br>
        2. Sélectionnez la date et l'horaire souhaités.<br>
        3. Confirmez en ligne via MonCash, NatCash ou sur place.<br><br>
        <a href="${p}services.html" class="pb-btn pb-btn-primary" style="display:inline-flex;padding:.45rem 1.1rem;font-size:.78rem;text-decoration:none;">Prendre Rendez-vous</a>`;
        addAssistantMessage(resp, false);
      }, 350);
      break;

    case 'location':
      addUserMessage("Où êtes-vous situés et quels sont vos horaires ?");
      setTimeout(() => {
        const resp = `<strong>Clinique Physio Balance :</strong><br>${PHYSIOBALANCE_INFO.address}<br><br>
         <strong>Horaires :</strong><br>${PHYSIOBALANCE_INFO.hours}<br><br>
         <strong>Téléphone :</strong> <a href="tel:+50933688796" style="color:#1A6FB5;font-weight:600;">${PHYSIOBALANCE_INFO.phone}</a>`;
        addAssistantMessage(resp, false);
      }, 350);
      break;

    case 'whatsapp':
      addUserMessage("Je souhaite discuter sur WhatsApp.");
      setTimeout(() => {
        const resp = `Notre coordination clinique vous répond rapidement sur WhatsApp :<br><br>
        <a href="${PHYSIOBALANCE_INFO.whatsappUrl}" target="_blank" rel="noopener" class="pb-btn pb-btn-blue" style="display:inline-flex;padding:.5rem 1.2rem;font-size:.8rem;text-decoration:none;">Ouvrir WhatsApp (+509 3368-8796 / 3882-6099)</a>`;
        addAssistantMessage(resp, false);
      }, 350);
      break;
  }
}

function handleUserSend() {
  const input = document.getElementById('chat-input');
  if (!input) return;
  const text = input.value.trim();
  if (!text) return;

  addUserMessage(text);
  input.value = '';
  setTimeout(() => respondToQuery(text), 400);
}

function respondToQuery(query) {
  const q = query.toLowerCase();
  const p = getPagesPrefix();

  if (q.includes('prix') || q.includes('tarif') || q.includes('combien') || q.includes('koban') || q.includes('pri') || q.includes('physio') || q.includes('massage') || q.includes('dos') || q.includes('douleur')) {
    let resp = "<strong>Voici nos soins et tarifs chez Physio Balance :</strong><br><br>";
    PHYSIOBALANCE_INFO.services.forEach(s => {
      resp += `• <strong>${s.name}</strong> (${s.duration}) — <strong>${s.price}</strong><br><small style="color:#52637A;display:block;margin-bottom:0.4rem;">${s.desc}</small>`;
    });
    resp += `<br><a href='${p}services.html' class='pb-btn pb-btn-primary' style='display:inline-flex;padding:.45rem 1.1rem;font-size:.78rem;text-decoration:none;'>Réserver en Ligne</a>`;
    addAssistantMessage(resp, true);
  } else if (q.includes('rendez-vous') || q.includes('reserver') || q.includes('rezève') || q.includes('booking') || q.includes('dispo') || q.includes('randevou')) {
    let resp = `<strong>Réserver votre séance chez Physio Balance :</strong><br><br>1. Sélectionnez votre protocole de soin.<br>2. Choisissez votre date et créneau horaire.<br>3. Validez votre rendez-vous en clinique ou à domicile.<br><br><a href='${p}services.html' class='pb-btn pb-btn-primary' style='display:inline-flex;padding:.4rem 1rem;font-size:.78rem;text-decoration:none;'>Prendre Rendez-vous</a>`;
    addAssistantMessage(resp, false);
  } else if (q.includes('adresse') || q.includes('kote') || q.includes('petion') || q.includes('pétion') || q.includes('rebecca') || q.includes('darguin') || q.includes('delmas') || q.includes('lieu') || q.includes('localisation')) {
    addAssistantMessage(`Notre clinique est située à :<br><strong>${PHYSIOBALANCE_INFO.address}</strong>.<br>Accueil calme et stationnement sécurisé sur place.`, false);
  } else if (q.includes('heure') || q.includes('ouvert') || q.includes('horaire') || q.includes('lè')) {
    addAssistantMessage(`Nous vous accueillons <strong>${PHYSIOBALANCE_INFO.hours}</strong>.`, false);
  } else if (q.includes('whatsapp') || q.includes('telephone') || q.includes('numero') || q.includes('rele')) {
    addAssistantMessage(`Joignez-nous au <a href="tel:+50933688796" style="color:#1A6FB5;"><strong>${PHYSIOBALANCE_INFO.phone}</strong></a> ou sur WhatsApp :<br><br><a href="${PHYSIOBALANCE_INFO.whatsappUrl}" target="_blank" rel="noopener" class="pb-btn pb-btn-blue" style="display:inline-flex;padding:.4rem 1rem;font-size:.78rem;text-decoration:none;">Discuter sur WhatsApp</a>`, false);
  } else if (q.includes('bonjour') || q.includes('salut') || q.includes('bonsoir') || q.includes('alo') || q.includes('hello')) {
    addAssistantMessage("Bonjour. Comment pouvons-nous vous aider aujourd'hui ? Souhaitez-vous consulter nos soins de physiothérapie ou planifier un bilan ?", true);
  } else {
    addAssistantMessage(`Merci pour votre message. Un praticien ou coordinateur Physio Balance vous répond directement sur WhatsApp :<br><br><a href='${PHYSIOBALANCE_INFO.whatsappUrl}' target='_blank' rel='noopener' class='pb-btn pb-btn-blue' style='display:inline-flex;padding:.45rem 1.1rem;font-size:.78rem;text-decoration:none;'>Contacter sur WhatsApp (+509 3368-8796 / 3882-6099)</a>`, true);
  }

  if (supabase && currentUser) {
    try {
      supabase.from('physiobalance_chat_messages').insert({
        sender_email: currentUser.email,
        message: query,
        sender_role: 'client'
      }).then();
    } catch (e) {}
  }
}

function scrollToBottom() {
  const container = document.getElementById('chat-messages');
  if (container) container.scrollTop = container.scrollHeight;
}

function escapeHtml(text) {
  const div = document.createElement('div');
  div.textContent = text || '';
  return div.innerHTML;
}

if (typeof document !== 'undefined') {
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initChatWidget);
  } else {
    initChatWidget();
  }
}
