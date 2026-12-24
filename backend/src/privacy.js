// Trang Chính Sách Quyền Riêng Tư: GET /privacy (?lang=vi|en, mặc định theo Accept-Language).
// Nội dung phải khớp dữ liệu thật server lưu. Đổi bảng D1, thời hạn lưu, SDK, quảng cáo hay thanh toán
// → sửa CẢ HAI ngôn ngữ và UPDATED. Người phát hành + email: PUBLISHER_NAME, PRIVACY_CONTACT trong wrangler.toml.

export const UPDATED = '2026-12-24';

const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

const PAGES = {
  vi: {
    title: 'Chính Sách Quyền Riêng Tư',
    updated: 'Cập nhật ngày 24/12/2026',
    other: ['en', 'English'],
    rowHead: ['Dữ liệu', 'Dùng để làm gì', 'Giữ bao lâu'],
    contact: (c) => (c ? `Gửi email tới <a href="mailto:${c}">${c}</a>.` : 'Liên hệ qua mục hỗ trợ trên trang của trò chơi ở cửa hàng ứng dụng.'),
    who: (p) => (p ? `Trò chơi do ${p} phát hành (“chúng tôi”).` : '“Chúng tôi” là nhà phát hành trò chơi, ghi trên trang của trò chơi ở cửa hàng ứng dụng.'),
    intro: 'Bạn chơi được mà không cần đăng ký. Chúng tôi không hỏi email, số điện thoại hay tên thật, không có quảng cáo, và không bán dữ liệu của bạn.',
    collectTitle: 'Dữ liệu trên máy chủ',
    collectIntro: 'Khi có mạng, trò chơi tự tạo một tài khoản ẩn danh để lưu tiến trình và chạy các tính năng trực tuyến. Không có mạng, trò chơi vẫn chạy và dữ liệu nằm trên máy bạn.',
    rows: [
      ['Mã tài khoản, mã khôi phục, mã cài đặt ngẫu nhiên, loại nền tảng (ví dụ iOS, Android), thời điểm tạo và đăng nhập gần nhất', 'Đăng nhập và khôi phục tài khoản. Mã cài đặt do trò chơi tự sinh, không phải mã phần cứng; máy chủ chỉ lưu dạng băm.', 'Tới khi bạn xoá tài khoản. Phiên đăng nhập hết hạn sau 180 ngày không dùng.'],
      ['Bản lưu trò chơi: nhân vật, vật phẩm, tiến trình, tên nhân vật', 'Lưu đám mây và chuyển sang máy khác', 'Tới khi bạn xoá tài khoản'],
      ['Tên nhân vật, điểm, lớp, cấp, lực chiến', 'Bảng xếp hạng. <strong>Người chơi khác thấy được.</strong>', 'Tới khi bạn xoá tài khoản'],
      ['Bản sao sức mạnh nhân vật (“bóng ma”), gồm tên nhân vật', 'Đấu Bóng Ma. <strong>Người chơi khác thấy được.</strong>', 'Tới khi bạn xoá tài khoản, hoặc 60 ngày không cập nhật'],
      ['Thư trong trò chơi và quà', 'Gửi phần thưởng', 'Tới khi bạn xoá tài khoản'],
      ['Địa chỉ IP dạng băm', 'Chống spam và tấn công', 'Tối đa khoảng 2 ngày'],
      ['Số liệu chơi (ví dụ tầng Tháp đã qua, cấp Mùa, món đã chạm trong cửa hàng), <strong>chỉ khi bạn đồng ý</strong>', 'Cân bằng trò chơi. Không kèm tên hay bản lưu, chỉ gắn với một mã băm.', '30 ngày, sau đó chỉ còn số tổng hợp không gắn với người chơi'],
    ],
    nameNote: 'Tên nhân vật hiện công khai, nên đừng dùng tên thật hay thông tin cá nhân.',
    notTitle: 'Dữ liệu chúng tôi không thu thập',
    not: 'Vị trí, danh bạ, ảnh, micro, camera, mã định danh quảng cáo và thông tin thanh toán. Trò chơi không chứa công cụ quảng cáo hay theo dõi của bên thứ ba.',
    shareTitle: 'Ai xử lý dữ liệu',
    share: 'Máy chủ chạy trên <a href="https://www.cloudflare.com/privacypolicy/">Cloudflare</a>. Cloudflare xử lý địa chỉ IP khi chuyển kết nối, và dữ liệu có thể được lưu hoặc xử lý ngoài nước bạn đang sống. Chúng tôi chỉ cung cấp dữ liệu cho bên khác khi pháp luật bắt buộc.',
    basisTitle: 'Cơ sở pháp lý',
    basis: 'Chúng tôi xử lý dữ liệu tài khoản để cung cấp tính năng trực tuyến, dữ liệu chống lạm dụng vì lợi ích chính đáng là giữ máy chủ an toàn, và số liệu chơi dựa trên sự đồng ý của bạn.',
    choiceTitle: 'Quyền lựa chọn của bạn',
    choices: [
      '<strong>Tắt số liệu chơi:</strong> mở Tài Khoản, tắt “Gửi dữ liệu sử dụng ẩn danh”. Mặc định là tắt.',
      '<strong>Xoá dữ liệu:</strong> mở Tài Khoản, chọn “Xoá dữ liệu tài khoản”. Dữ liệu trên máy chủ bị xoá ngay; bản sao lưu dự phòng của hệ thống có thể còn tới 30 ngày. Bản lưu trên máy mất khi bạn gỡ trò chơi.',
      '<strong>Đã gỡ trò chơi:</strong> cài lại, nhập mã khôi phục trong Tài Khoản, rồi chọn xoá.',
      '<strong>Xem, sửa, nhận bản sao hoặc phản đối:</strong> liên hệ chúng tôi. Tuỳ nơi bạn sống, bạn cũng có quyền khiếu nại với cơ quan bảo vệ dữ liệu.',
    ],
    kidsTitle: 'Trẻ em',
    kids: 'Trò chơi không nhắm tới trẻ dưới 13 tuổi và chúng tôi không cố ý thu thập thông tin cá nhân của trẻ. Phụ huynh có thể xoá dữ liệu theo cách ở trên hoặc liên hệ chúng tôi.',
    safeTitle: 'Bảo mật',
    safe: 'Dữ liệu được mã hoá khi truyền (HTTPS). Mã khôi phục giống như mật khẩu: ai có mã đều vào được tài khoản, nên đừng chia sẻ.',
    changeTitle: 'Thay đổi',
    change: 'Khi chính sách đổi, chúng tôi cập nhật trang này và ngày ở đầu trang.',
    contactTitle: 'Liên hệ',
  },
  en: {
    title: 'Privacy Policy',
    updated: 'Updated 24 December 2026',
    other: ['vi', 'Tiếng Việt'],
    rowHead: ['Data', 'Why we use it', 'How long we keep it'],
    contact: (c) => (c ? `Email <a href="mailto:${c}">${c}</a>.` : 'Contact us through the support link on the game’s app store page.'),
    who: (p) => (p ? `The game is published by ${p} (“we”).` : '“We” means the publisher named on the game’s app store page.'),
    intro: 'You can play without signing up. We do not ask for your email, phone number or real name, we show no ads, and we do not sell your data.',
    collectTitle: 'Data on our server',
    collectIntro: 'When you are online, the game automatically creates an anonymous account to save your progress and run its online features. Without a connection the game still works and your data stays on your device.',
    rows: [
      ['Account ID, recovery code, random installation ID, platform (for example iOS or Android), and creation and last sign-in times', 'Signing in and recovering your account. The game generates the installation ID; it is not a hardware ID, and the server stores only a hash of it.', 'Until you delete the account. Sign-in sessions expire after 180 days without use.'],
      ['Game save: characters, items, progress, character name', 'Cloud saves and moving to another device', 'Until you delete the account'],
      ['Character name, score, class, level and power', 'Leaderboards. <strong>Visible to other players.</strong>', 'Until you delete the account'],
      ['A copy of your character’s strength (a “ghost”), including its name', 'Ghost Arena. <strong>Visible to other players.</strong>', 'Until you delete the account, or after 60 days without an update'],
      ['In-game mail and gifts', 'Delivering rewards', 'Until you delete the account'],
      ['Hashed IP address', 'Preventing spam and attacks', 'About 2 days at most'],
      ['Gameplay statistics (for example Spire floors cleared, Season level or shop items tapped), <strong>only if you agree</strong>', 'Balancing the game. Sent without your name or save, linked only to a hashed code.', '30 days, then only totals that are not linked to any player'],
    ],
    nameNote: 'Character names are public, so please do not use your real name or other personal information.',
    notTitle: 'Data we do not collect',
    not: 'Location, contacts, photos, microphone, camera, advertising identifiers and payment details. The game contains no third-party advertising or tracking tools.',
    shareTitle: 'Who processes the data',
    share: 'Our server runs on <a href="https://www.cloudflare.com/privacypolicy/">Cloudflare</a>. Cloudflare processes IP addresses to deliver connections, and data may be stored or processed outside the country where you live. We give data to others only when the law requires it.',
    basisTitle: 'Legal basis',
    basis: 'We process account data to provide the online features, abuse-prevention data for our legitimate interest in keeping the server safe, and gameplay statistics with your consent.',
    choiceTitle: 'Your choices',
    choices: [
      '<strong>Turn off gameplay statistics:</strong> open Account and turn off “Send anonymous usage data”. It is off by default.',
      '<strong>Delete your data:</strong> open Account and choose “Delete account data”. Data on the server is deleted immediately; system backups may remain for up to 30 days. Saves on your device are removed when you uninstall the game.',
      '<strong>Already uninstalled:</strong> reinstall the game, enter your recovery code in Account, then delete.',
      '<strong>Access, correct, receive a copy or object:</strong> contact us. Depending on where you live, you may also complain to a data protection authority.',
    ],
    kidsTitle: 'Children',
    kids: 'The game is not directed at children under 13, and we do not knowingly collect their personal information. Parents can delete data as described above or contact us.',
    safeTitle: 'Security',
    safe: 'Data is encrypted in transit (HTTPS). Your recovery code works like a password: anyone who has it can open your account, so do not share it.',
    changeTitle: 'Changes',
    change: 'When this policy changes, we update this page and the date at the top.',
    contactTitle: 'Contact',
  },
};

const CSS = `:root{color-scheme:light dark;--bg:#f6efdf;--ink:#3a2a1c;--soft:#6b5642;--line:#d5c19a;--link:#7a3fb8}
@media(prefers-color-scheme:dark){:root{--bg:#211a14;--ink:#f0e6d2;--soft:#c2b094;--line:#4d3f30;--link:#c9a2f2}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.6 system-ui,-apple-system,"Segoe UI",Roboto,sans-serif}
main{max-width:46rem;margin:0 auto;padding:2rem 1.25rem 4rem}header{border-bottom:2px solid var(--line);padding-bottom:1rem;margin-bottom:1.5rem}
.top{display:flex;justify-content:space-between;gap:1rem;color:var(--soft)}h1{font-size:2rem;line-height:1.2;margin:.75rem 0 .25rem;text-wrap:balance}
h2{font-size:1.25rem;line-height:1.3;margin:2.25rem 0 .5rem}p{margin:.5rem 0}.soft{color:var(--soft)}a{color:var(--link)}li{margin:.5rem 0}ul{padding-left:1.25rem}
table{width:100%;border-collapse:collapse;margin:1rem 0;font-size:.95rem}th,td{text-align:left;vertical-align:top;padding:.7rem .75rem .7rem 0;border-bottom:1px solid var(--line)}th{color:var(--soft)}td{width:33%}
@media(max-width:600px){thead{display:none}tr{display:block;border-bottom:1px solid var(--line);padding:.75rem 0}td{display:block;width:auto;border:0;padding:.15rem 0}td:first-child{font-weight:600}td::before{content:attr(data-h) ": ";color:var(--soft)}td:first-child::before{content:none}}`;

export function pickLang(url, request) {
  const q = (url.searchParams.get('lang') || '').toLowerCase();
  if (q) return q.startsWith('vi') ? 'vi' : 'en';
  return /^\s*vi\b/i.test(request.headers.get('Accept-Language') || '') ? 'vi' : 'en';
}

export function renderPrivacy(lang, env = {}) {
  const p = PAGES[lang];
  const section = (title, body, id = '') => `<h2${id ? ` id="${id}"` : ''}>${title}</h2>${body}`;
  const para = (s) => `<p>${s}</p>`;
  const rows = p.rows.map((r) => `<tr>${r.map((c, i) => `<td data-h="${p.rowHead[i]}">${c}</td>`).join('')}</tr>`).join('');
  return `<!DOCTYPE html>
<html lang="${lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${p.title} · Chronicles of Aether</title><style>${CSS}</style></head><body><main>
<header><div class="top"><span>Chronicles of Aether</span><a href="?lang=${p.other[0]}" lang="${p.other[0]}">${p.other[1]}</a></div>
<h1>${p.title}</h1><p class="soft">${p.updated}</p></header>
${para(p.intro)}${para(p.who(esc(env.PUBLISHER_NAME || '')))}
${section(p.collectTitle, para(p.collectIntro) + `<table><thead><tr>${p.rowHead.map((h) => `<th>${h}</th>`).join('')}</tr></thead><tbody>${rows}</tbody></table>` + para(p.nameNote))}
${section(p.notTitle, para(p.not))}
${section(p.shareTitle, para(p.share))}
${section(p.choiceTitle, `<ul>${p.choices.map((c) => `<li>${c}</li>`).join('')}</ul>`, 'delete')}
${section(p.basisTitle, para(p.basis))}
${section(p.kidsTitle, para(p.kids))}
${section(p.safeTitle, para(p.safe))}
${section(p.changeTitle, para(p.change))}
${section(p.contactTitle, para(p.contact(esc(env.PRIVACY_CONTACT || ''))), 'contact')}
</main></body></html>`;
}

/** GET /privacy: trang tĩnh, không cookie, không script, không đụng D1. */
export function handlePrivacy(request, env, _auth, url) {
  return new Response(renderPrivacy(pickLang(url, request), env), {
    headers: {
      'Content-Type': 'text/html; charset=utf-8',
      'Cache-Control': 'public, max-age=300',
      Vary: 'Accept-Language',
      'Content-Security-Policy': "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'",
      'X-Content-Type-Options': 'nosniff',
      'Referrer-Policy': 'no-referrer',
    },
  });
}
