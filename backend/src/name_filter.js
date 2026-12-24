// Lọc tên hiển thị công khai. LISTS phải giống hệt data/liveops/name_filter.json (test so khớp);
// thuật toán giống prototype/net/name_filter.gd. Tiếng Việt so nguyên từ CÓ DẤU để không bắt nhầm ("lớn", "các").

export const LISTS = {
  "leet": {"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "@": "a", "$": "s", "!": "i"},
  "fold": {
    "a": "àáảãạăằắẳẵặâầấẩẫậäåā", "c": "ç", "d": "đ", "e": "èéẻẽẹêềếểễệëē", "i": "ìíỉĩịïîī", "n": "ñ",
    "o": "òóỏõọôồốổỗộơờớởỡợöøō", "s": "š", "u": "ùúủũụưừứửữựüûū", "y": "ỳýỷỹỵÿ", "z": "ž"
  },
  "contains": ["fuck", "motherf", "nigger", "nigga", "faggot", "asshole", "bitch", "whore", "pussy", "blowjob", "porn", "hitler",
    "arschloch", "hurensohn", "fotze", "wichser", "hijodeputa", "connard", "salope", "encule", "caralho", "buceta", "kontol", "ngentot"],
  "words": ["địt", "đụ", "đụt", "đéo", "đĩ", "điếm", "lồn", "cặc", "buồi", "dái", "đcm", "đkm", "đmm", "djt", "dcm", "dkm", "dmm", "vcl", "vkl", "clgt", "cmm"],
  "words_folded": ["cunt", "shit", "slut", "rape", "rapist", "nazi", "penis", "vagina", "puta", "puto", "mierda", "cabron", "pendejo", "maricon",
    "putain", "pute", "merda", "porra", "viado", "memek", "bangsat", "jancok", "admin", "administrator", "moderator", "gamemaster"]
};

const FOLD = new Map(Object.entries(LISTS.fold).flatMap(([base, chars]) => [...chars].map((c) => [c, base])));
const isLetter = (c) => (c >= 'a' && c <= 'z') || FOLD.has(c);
const fold = (s) => [...s].map((c) => FOLD.get(c) || c).join('');

export function nameAllowed(value) {
  const text = [...value.normalize('NFC').toLowerCase()].map((c) => LISTS.leet[c] || c);
  const words = text.map((c) => (isLetter(c) ? c : ' ')).join('').split(' ').filter(Boolean);
  if (words.some((w) => LISTS.words.includes(w) || LISTS.words_folded.includes(fold(w)))) return false;
  const squashed = fold(words.join(''));
  const collapsed = squashed.replace(/(.)\1{2,}/g, '$1');
  return !LISTS.contains.some((bad) => squashed.includes(bad) || collapsed.includes(bad));
}
