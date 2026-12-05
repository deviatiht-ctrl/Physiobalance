/**
 * Physio Balance - Premium Navbar Announcement Banner Module
 * Injects a highly responsive, mobile-optimized banner at the very top of the page.
 * Prompts new users to register or login with clear, tap-friendly buttons to simplify bookings & purchases.
 */

const isInsidePages = window.location.pathname.includes('/pages/');

export function initRegistrationPopup() {
  // 1. Exclude banner on login, register, and admin pages
  const currentPath = window.location.pathname.toLowerCase();
  const excludedPages = ['login.html', 'register.html', 'admin.html', 'admin/'];
  if (excludedPages.some(page => currentPath.includes(page))) {
    console.log('Banner skipped on this page.');
    return;
  }

  // 2. Check if the user already dismissed the banner for this session
  const sessionDismissed = sessionStorage.getItem('physiobalance:popup_dismissed');

  if (sessionDismissed === 'true') {
    console.log('Banner dismissed for this session.');
    return;
  }

  // Wait 1.5 seconds and display the elegant announcement banner
  setTimeout(async () => {
    // Perform an asynchronous check for Supabase session just in case
    try {
      const sb = window.physioBalanceSupabase || window.supabaseClient;
      if (sb) {
        const { data: { session } } = await sb.auth.getSession();
        if (session?.user) {
          console.log('Active Supabase session found, skipping banner.');
          
          // Sync Supabase Database profiles table to localStorage to keep user data updated
          await syncSupabaseProfile(sb, session.user);
          return;
        }
      }
    } catch (e) {
      console.warn('Could not check Supabase session for banner:', e);
    }

    // Double check to prevent double render
    if (sessionStorage.getItem('physiobalance:popup_dismissed')) {
      return;
    }

    injectStyles();
    injectBanner();
  }, 1500);
}

// Syncs Supabase database profile to localStorage
async function syncSupabaseProfile(sb, user) {
  try {
    const { data: profileData, error } = await sb
      .from('physiobalance_profiles')
      .select('*')
      .eq('id', user.id)
      .single();
      
    if (profileData && !error) {
      const nameParts = (profileData.full_name || '').split(/\s+/);
      const firstName = nameParts[0] || '';
      const lastName = nameParts.slice(1).join(' ') || '';
      
      const profile = {
        fullName: profileData.full_name || '',
        firstName,
        lastName,
        email: profileData.email || user.email || '',
        phone: profileData.phone || '',
        address: profileData.address || '',
        registeredAt: profileData.created_at || new Date().toISOString()
      };
      
      localStorage.setItem('physiobalance:user_profile', JSON.stringify(profile));
      console.log('Synced Supabase profiles table to localStorage:', profile);
    }
  } catch (syncErr) {
    console.warn('Failed to sync profile database to local storage:', syncErr);
  }
}

// Injects custom CSS styling for the luxury top banner
function injectStyles() {
  if (document.getElementById('physiobalance-banner-styles')) return;

  const styleEl = document.createElement('style');
  styleEl.id = 'physiobalance-banner-styles';
  styleEl.textContent = `
    /* Serene Clinical Alert Banner — Obsidian, White & Ocean Blue */
    .pb-alert-banner {
      background: linear-gradient(90deg, #090D16 0%, #0A2540 50%, #090D16 100%) !important;
      color: #FFFFFF !important;
      border-bottom: 1px solid rgba(191, 224, 247, 0.25) !important;
      padding: 0.5rem 2.5rem 0.5rem 1rem;
      position: relative;
      z-index: 9999;
      display: flex;
      justify-content: center;
      align-items: center;
      font-family: var(--pb-font-sans, 'Plus Jakarta Sans', sans-serif);
      font-size: 0.82rem;
      font-weight: 500;
      text-align: center;
      box-shadow: 0 4px 16px rgba(9, 13, 22, 0.16);
      opacity: 0;
      transform: translateY(-100%);
      transition: all 0.45s cubic-bezier(0.19, 1, 0.22, 1);
      width: 100%;
      box-sizing: border-box;
    }

    .pb-alert-banner.active {
      opacity: 1;
      transform: translateY(0);
    }

    .pb-alert-content {
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 0.65rem;
      flex-wrap: wrap;
      width: 100%;
      max-width: 1100px;
    }

    .pb-alert-text {
      margin: 0;
      color: #E2EEF9 !important;
      font-size: 0.82rem !important;
      line-height: 1.35;
    }

    .pb-alert-text strong {
      color: #FFFFFF !important;
      font-weight: 700;
    }

    .pb-alert-buttons {
      display: inline-flex;
      align-items: center;
      gap: 0.45rem;
    }

    /* Compact Pill Buttons */
    .pb-alert-btn {
      background: #FFFFFF;
      color: #090D16 !important;
      padding: 0.28rem 0.78rem;
      border-radius: 9999px;
      font-size: 0.74rem;
      font-weight: 700;
      white-space: nowrap;
      display: inline-flex;
      align-items: center;
      transition: all 0.2s ease;
      text-decoration: none !important;
      border: 1px solid #FFFFFF;
      cursor: pointer;
    }

    .pb-alert-btn:hover {
      background: #ECF4FB;
      border-color: #BFE0F7;
      color: #0F4C81 !important;
      transform: translateY(-1px);
    }

    .pb-alert-btn.primary {
      background: #1A6FB5;
      color: #FFFFFF !important;
      border-color: #1A6FB5;
    }

    .pb-alert-btn.primary:hover {
      background: #2E8BC0;
      color: #FFFFFF !important;
      border-color: #2E8BC0;
    }

    /* Subtle Close Button */
    .pb-alert-close {
      position: absolute;
      right: 0.75rem;
      top: 50%;
      transform: translateY(-50%);
      background: none;
      border: none;
      color: rgba(250, 248, 245, 0.75);
      cursor: pointer;
      padding: 4px;
      display: flex;
      align-items: center;
      justify-content: center;
      border-radius: 50%;
      transition: all 0.2s ease;
    }

    .pb-alert-close:hover {
      color: #F6FAFD;
      background: rgba(255, 255, 255, 0.1);
    }

    .pb-alert-close i,
    .pb-alert-close svg {
      width: 15px;
      height: 15px;
    }

    /* Compact Mobile Styling */
        @media (max-width: 768px) {
      .pb-alert-banner {
        font-size: 0.74rem;
        padding: 0.4rem 2rem 0.4rem 0.75rem;
      }
      
      .pb-alert-content {
        gap: 0.35rem;
      }

      .pb-alert-text {
        font-size: 0.74rem !important;
      }
      
      .pb-alert-btn {
        padding: 0.2rem 0.55rem;
        font-size: 0.7rem;
      }
    }

    @media (max-width: 540px) {
      .pb-alert-banner {
        padding: 0.4rem 2rem 0.4rem 0.6rem;
      }
      .pb-alert-content {
        flex-direction: column;
        gap: 0.3rem;
        text-align: center;
      }
      .pb-alert-text {
        font-size: 0.72rem !important;
        line-height: 1.25;
      }
      .pb-alert-buttons {
        gap: 0.35rem;
      }
      .pb-alert-btn {
        padding: 0.2rem 0.5rem;
        font-size: 0.7rem;
      }
    }
  `;
  document.head.appendChild(styleEl);
}

// Injects the banner element at the very top of document.body
function injectBanner() {
  if (document.getElementById('physiobalance-alert-banner')) return;

  const registerUrl = isInsidePages ? './register.html' : './pages/register.html';
  const loginUrl = isInsidePages ? './login.html' : './pages/login.html';

  const bannerHtml = `
    <div class="pb-alert-banner" id="physiobalance-alert-banner" role="alert">
      <div class="pb-alert-content">
        <p class="pb-alert-text">
          Nouveau chez <strong>Physio Balance</strong> ? Planifiez vos soins de détente :
        </p>
        <div class="pb-alert-buttons">
          <a href="${registerUrl}" class="pb-alert-btn primary">Créer un compte</a>
          <a href="${loginUrl}" class="pb-alert-btn">Se connecter</a>
        </div>
      </div>
      <button class="pb-alert-close" id="pb-alert-close-btn" aria-label="Fermer">
        <i data-lucide="x"></i>
      </button>
    </div>
  `;

  // Prepend to document.body so it sits cleanly at the very top
  document.body.insertAdjacentHTML('afterbegin', bannerHtml);

  // Initialize Lucide icon inside banner
  if (window.lucide) {
    lucide.createIcons();
  }

  const banner = document.getElementById('physiobalance-alert-banner');
  const closeBtn = document.getElementById('pb-alert-close-btn');

  const dismissBanner = () => {
    sessionStorage.setItem('physiobalance:popup_dismissed', 'true');
    banner.classList.remove('active');
    setTimeout(() => {
      banner.remove();
    }, 450);
  };

  // Smooth slide down animation
  requestAnimationFrame(() => {
    banner.classList.add('active');
  });

  // User click close
  closeBtn.addEventListener('click', dismissBanner);

  // Auto-dismiss after 7.5 seconds so it doesn't stay permanently
  const autoTimer = setTimeout(() => {
    if (document.body.contains(banner)) {
      dismissBanner();
    }
  }, 7500);

  // Clear autoTimer if user interacts
  closeBtn.addEventListener('click', () => clearTimeout(autoTimer));
}
