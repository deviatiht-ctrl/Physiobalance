// Physio Balance Email Templates for Brevo.com (Calm Blue / White / Obsidian)

const LOGO_URL = 'https://physiobalance.ht/assets/images/logo-physiobalance.png';

const safeFormatDate = (dateStr) => {
  if (!dateStr) return '';
  const match = typeof dateStr === 'string' ? dateStr.match(/^(\d{4})-(\d{2})-(\d{2})/) : null;
  if (match) {
    const y = parseInt(match[1], 10);
    const m = parseInt(match[2], 10);
    const d = parseInt(match[3], 10);
    return new Date(y, m - 1, d).toLocaleDateString('fr-FR', {
      weekday: 'long',
      year: 'numeric',
      month: 'long',
      day: 'numeric'
    });
  }
  const date = new Date(dateStr);
  return date.toLocaleDateString('fr-FR', {
    weekday: 'long',
    year: 'numeric',
    month: 'long',
    day: 'numeric'
  });
};

const formatPaymentMethod = (pm) => {
  if (!pm) return '—';
  if (String(pm).startsWith('other:')) return String(pm).slice(6);
  const labels = { moncash: 'MonCash', natcash: 'NatCash', bank: 'Virement bancaire', cash: 'Sur place' };
  return labels[pm] || pm;
};

const BASE_STYLES = `
  body { font-family: 'Plus Jakarta Sans', 'Inter', Arial, sans-serif; background-color: #F6FAFD; margin: 0; padding: 24px; color: #090D16; }
  .container { max-width: 600px; margin: 0 auto; background: #FFFFFF; border-radius: 16px; overflow: hidden; border: 1px solid #DCE8F4; box-shadow: 0 10px 30px rgba(10,37,64,0.08); }
  .header { background: linear-gradient(135deg, #090D16 0%, #0F4C81 100%); padding: 32px 40px; text-align: center; }
  .logo { max-width: 84px; height: auto; border-radius: 14px; }
  .brand-name { color: #FFFFFF; font-size: 20px; font-weight: 700; letter-spacing: 0.08em; margin-top: 12px; text-transform: uppercase; }
  .content { padding: 36px 40px; color: #090D16; }
  .greeting { font-size: 20px; font-weight: 700; margin-bottom: 16px; color: #090D16; }
  .message { font-size: 15px; line-height: 1.7; color: #52637A; margin-bottom: 20px; }
  .details-box { background: #F6FAFD; border-left: 4px solid #1A6FB5; padding: 18px 20px; margin: 22px 0; border-radius: 0 12px 12px 0; }
  .detail-row { display: flex; justify-content: space-between; padding: 8px 0; border-bottom: 1px solid #DCE8F4; font-size: 14px; }
  .detail-row:last-child { border-bottom: none; }
  .detail-label { font-weight: 600; color: #0F4C81; }
  .detail-value { color: #090D16; font-weight: 500; }
  .cta-button { display: inline-block; background: #090D16; color: #FFFFFF !important; padding: 14px 30px; border-radius: 999px; text-decoration: none; font-weight: 600; font-size: 15px; margin-top: 16px; }
  .footer { background: #090D16; padding: 24px 40px; text-align: center; color: #BFE0F7; font-size: 13px; }
  .footer a { color: #60A5FA; text-decoration: none; }
  .badge { display: inline-block; padding: 5px 12px; border-radius: 999px; font-size: 12px; font-weight: 600; }
  .badge.pending { background: #ECF4FB; color: #0F4C81; }
  .badge.confirmed { background: #E6F2FC; color: #1A6FB5; }
`;

export function clientConfirmationEmail(reservation) {
  return `
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <style>${BASE_STYLES}</style>
</head>
<body>
  <div class="container">
    <div class="header">
      <img src="${LOGO_URL}" alt="Physio Balance" class="logo">
      <div class="brand-name">Physio Balance</div>
    </div>
    <div class="content">
      <p class="greeting">Bonjour ${reservation.user_name || 'Cher patient'},</p>
      <p class="message">Merci pour votre demande de rendez-vous chez Physio Balance. Votre dossier est bien enregistré et notre équipe clinique le traite avec attention.</p>

      <div class="details-box">
        <div class="detail-row"><span class="detail-label">Numéro de réservation</span><span class="detail-value">${reservation.reservation_number}</span></div>
        <div class="detail-row"><span class="detail-label">Soin</span><span class="detail-value">${reservation.service}</span></div>
        <div class="detail-row"><span class="detail-label">Date</span><span class="detail-value">${safeFormatDate(reservation.date)}</span></div>
        <div class="detail-row"><span class="detail-label">Heure</span><span class="detail-value">${reservation.time}</span></div>
        <div class="detail-row"><span class="detail-label">Lieu</span><span class="detail-value">${reservation.location}</span></div>
        <div class="detail-row"><span class="detail-label">Statut</span><span class="detail-value"><span class="badge pending">En attente de confirmation</span></span></div>
        <div class="detail-row"><span class="detail-label">Total</span><span class="detail-value">${reservation.total_amount?.toLocaleString() || '—'} HTG</span></div>
        <div class="detail-row"><span class="detail-label">Mode de paiement</span><span class="detail-value">${formatPaymentMethod(reservation.payment_method)}</span></div>
      </div>

      <p class="message">Vous recevrez un message de confirmation dès validation de votre créneau. Pour toute question : +509 3368-8796 / 3882-6099 ou pphysiobalance@gmail.com.</p>
      <a href="https://physiobalance.ht/pages/orders.html" class="cta-button">Voir mon rendez-vous</a>
    </div>
    <div class="footer">
      <p>© ${new Date().getFullYear()} Physio Balance. Tous droits réservés.</p>
      <p>Angle des Rues Rebecca et Darguin, Pétion-Ville, Haïti</p>
    </div>
  </div>
</body>
</html>`;
}

export function adminNotificationEmail(reservation) {
  return `
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <style>${BASE_STYLES}</style>
</head>
<body>
  <div class="container">
    <div class="header">
      <img src="${LOGO_URL}" alt="Physio Balance" class="logo">
      <div class="brand-name">Physio Balance · Admin</div>
    </div>
    <div class="content">
      <p class="greeting">Nouveau rendez-vous reçu</p>
      <p class="message">Un patient vient de soumettre une réservation :</p>

      <div class="details-box">
        <div class="detail-row"><span class="detail-label">Numéro</span><span class="detail-value">${reservation.reservation_number}</span></div>
        <div class="detail-row"><span class="detail-label">Patient</span><span class="detail-value">${reservation.user_name}</span></div>
        <div class="detail-row"><span class="detail-label">Email</span><span class="detail-value">${reservation.user_email}</span></div>
        <div class="detail-row"><span class="detail-label">Téléphone</span><span class="detail-value">${reservation.phone || '—'}</span></div>
        <div class="detail-row"><span class="detail-label">Paiement</span><span class="detail-value">${formatPaymentMethod(reservation.payment_method)}</span></div>
        <div class="detail-row"><span class="detail-label">Soin</span><span class="detail-value">${reservation.service}</span></div>
        <div class="detail-row"><span class="detail-label">Date</span><span class="detail-value">${safeFormatDate(reservation.date)}</span></div>
        <div class="detail-row"><span class="detail-label">Heure</span><span class="detail-value">${reservation.time}</span></div>
        <div class="detail-row"><span class="detail-label">Montant total</span><span class="detail-value">${reservation.total_amount?.toLocaleString() || '—'} HTG</span></div>
        <div class="detail-row"><span class="detail-label">Acompte</span><span class="detail-value">${reservation.deposit_amount?.toLocaleString() || '—'} HTG</span></div>
        <div class="detail-row"><span class="detail-label">Statut paiement</span><span class="detail-value">${reservation.payment_status || 'En attente'}</span></div>
        <div class="detail-row"><span class="detail-label">Notes</span><span class="detail-value">${reservation.notes || '—'}</span></div>
      </div>

      <a href="https://physiobalance.ht/admin/reservations.html" class="cta-button">Gérer les rendez-vous</a>
    </div>
    <div class="footer">
      <p>© ${new Date().getFullYear()} Physio Balance. Tous droits réservés.</p>
    </div>
  </div>
</body>
</html>`;
}

export function adminConfirmationEmail(reservation) {
  return `
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <style>${BASE_STYLES}</style>
</head>
<body>
  <div class="container">
    <div class="header">
      <img src="${LOGO_URL}" alt="Physio Balance" class="logo">
      <div class="brand-name">Physio Balance</div>
    </div>
    <div class="content">
      <p class="greeting">Bonjour ${reservation.user_name || 'Cher patient'},</p>
      <p class="message">Votre rendez-vous est confirmé par notre clinique Physio Balance. Nous sommes prêts à vous accueillir.</p>

      <div class="details-box">
        <div class="detail-row"><span class="detail-label">Numéro de réservation</span><span class="detail-value">${reservation.reservation_number}</span></div>
        <div class="detail-row"><span class="detail-label">Soin</span><span class="detail-value">${reservation.service}</span></div>
        <div class="detail-row"><span class="detail-label">Date</span><span class="detail-value">${safeFormatDate(reservation.date)}</span></div>
        <div class="detail-row"><span class="detail-label">Heure</span><span class="detail-value">${reservation.time}</span></div>
        <div class="detail-row"><span class="detail-label">Lieu</span><span class="detail-value">${reservation.location}</span></div>
        <div class="detail-row"><span class="detail-label">Statut</span><span class="detail-value"><span class="badge confirmed">Confirmé</span></span></div>
      </div>

      <p class="message">Merci d'arriver 10 minutes avant votre séance dans une tenue confortable. Pour toute modification, prévenez-nous 24h à l'avance.</p>
      <a href="https://physiobalance.ht/pages/orders.html" class="cta-button">Voir mon rendez-vous</a>
    </div>
    <div class="footer">
      <p>© ${new Date().getFullYear()} Physio Balance. Tous droits réservés.</p>
      <p>Angle des Rues Rebecca et Darguin, Pétion-Ville, Haïti — +509 3368-8796 / 3882-6099</p>
    </div>
  </div>
</body>
</html>`;
}
