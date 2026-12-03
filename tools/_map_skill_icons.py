import json, glob, os, unicodedata, collections, sys
S = '/private/tmp/claude-501/-Users-apple-fantasty/28e693c4-a4c3-4a13-8b89-37cd482fd2b8/scratchpad'
files = {os.path.basename(f)[:-4]: f for f in glob.glob(S + '/gi/icons-master/*/*.svg')}
def norm(t):
    t = unicodedata.normalize('NFD', t.lower()).replace('đ', 'd')
    return ''.join(c for c in t if unicodedata.category(c) != 'Mn')
# (từ khoá đã bỏ dấu, [ứng viên game-icons theo thứ tự ưu tiên])
K = [
 ('khiên', ['shield-bash', 'checked-shield', 'shield-reflect', 'bordered-shield', 'shield', 'round-shield', 'templar-shield', 'shield-echoes', 'shield-impact']),
 ('thành lũy|thành luỹ', ['castle', 'stone-tower', 'tower-fall']), ('thành trì', ['castle', 'fortress', 'stone-tower']), ('pháo đài', ['fortress', 'castle', 'stone-wall']),
 ('bức tường', ['stone-wall', 'brick-wall']), ('phá giáp', ['broken-shield', 'shattered-sword', 'breastplate']), ('giáp', ['breastplate', 'chest-armor', 'armor-vest', 'lamellar']),
 ('lời thề', ['scroll-quill', 'oath', 'shaking-hands', 'stone-tablet']), ('bùa hộ', ['amulet', 'gem-pendant', 'necklace']),
 ('giáo', ['spear-hook', 'stone-spear', 'spear-feather', 'trident', 'barbed-spear', 'harpoon-trident', 'thrown-spear', 'sacrificial-dagger']),
 ('lao', ['thrown-spear', 'javelin', 'spear-feather']), ('chuỳ|chùy', ['flanged-mace', 'spiked-mace', 'mace-head', 'hammer-drop', 'gavel']),
 ('búa', ['war-axe', 'battle-axe', 'hammer-drop', 'flat-hammer', 'thor-hammer']), ('rìu', ['battle-axe', 'war-axe', 'axe-swing', 'sharp-axe', 'axe-in-stump']),
 ('lửa', ['fire-ray', 'fireball', 'flame', 'fire-wave', 'fire-ring', 'burning-meteor', 'fire-spell-cast', 'fire-breath', 'flamer', 'fire-bowl', 'campfire']),
 ('hoả|hỏa', ['fireball', 'fire-ray', 'flame', 'fire-wave', 'burning-meteor', 'fire-ring', 'fire-breath', 'fire-spell-cast']),
 ('cháy', ['burning-embers', 'flame', 'fire-dash']), ('thiêu', ['burning-meteor', 'fire-wave']), ('nham', ['lava', 'volcano', 'magma']),
 ('băng', ['ice-spear', 'frozen-orb', 'ice-bolt', 'snowflake-1', 'ice-spell-cast', 'frozen-block', 'ice-cube', 'icicles-aura', 'ice-shield', 'frost-emblem', 'ice-golem']),
 ('sương', ['frozen-orb', 'snowflake-2', 'fog', 'mist']), ('tuyết', ['snowflake-1', 'snowing']),
 ('sét', ['lightning-arc', 'lightning-bolt', 'lightning-storm', 'lightning-tree', 'lightning-branches', 'electric', 'lightning-shield', 'lightning-frequency']),
 ('lôi', ['lightning-storm', 'lightning-arc', 'thunder-struck', 'thunderball']), ('điện', ['electric', 'lightning-frequency']),
 ('lốc', ['whirlwind', 'tornado', 'spinning-sword', 'tornado-discs', 'vortex', 'wind-hole']), ('xoáy|xoay', ['spinning-sword', 'whirlwind', 'spinning-blades', 'vortex']),
 ('gió', ['wind-slap', 'whirlwind', 'tornado', 'feather', 'swirl-string', 'wing-cloak']),
 ('độc', ['poison-bottle', 'poison-cloud', 'acid', 'dripping-goo', 'snake-bite', 'poison-gas', 'deathcab', 'spider-web']),
 ('rắn', ['snake-bite', 'snake', 'cobra']), ('nhện', ['spider-web', 'spider-alt']),
 ('mưa tên', ['arrow-cluster', 'striking-arrows', 'arrow-flights']), ('tên', ['arrowed', 'arrow-scope', 'high-shot', 'bow-arrow', 'arrow-flights', 'striking-arrows', 'heavy-arrow', 'pierced-heart', 'bullseye', 'target-arrows', 'multiple-targets']),
 ('cung', ['bow-arrow', 'pocket-bow', 'high-shot', 'crossbow']), ('bắn', ['high-shot', 'bullseye', 'arrow-scope']),
 ('bẫy', ['bear-trap', 'wolf-trap', 'caltrops', 'spiked-trunk']), ('ưng', ['eagle-emblem', 'hawk-emblem', 'eagle-head']), ('diều', ['hawk-emblem', 'falcon-moon']), ('chim', ['raven', 'eagle-emblem', 'swallow']),
 ('sói', ['wolf-howl', 'wolf-head', 'wolf-trap']), ('gấu', ['bear-face', 'bear-head']), ('thú', ['beast-eye', 'paw', 'claw-slashes', 'wolf-howl', 'bear-face']), ('móng vuốt', ['claw-slashes', 'claws', 'paw']), ('vuốt', ['claw-slashes', 'claws']),
 ('bóng tối', ['shadow-follower', 'hooded-figure', 'invisible', 'ninja-mask', 'cloak-dagger', 'dark-squad']), ('bóng', ['shadow-follower', 'hooded-figure', 'ninja-mask', 'invisible', 'cloak-dagger']),
 ('ẩn thân', ['invisible', 'hooded-figure']), ('tàng hình', ['invisible']), ('ám sát', ['backstab', 'ninja-mask', 'cloak-dagger']), ('sau lưng', ['backstab']),
 ('phi đao', ['thrown-daggers', 'thrown-knife', 'shuriken']), ('dao', ['curvy-knife', 'plain-dagger', 'daggers', 'thrown-daggers', 'sai', 'stiletto', 'bowie-knife', 'dripping-knife', 'switchblade']),
 ('găm|gầm', ['plain-dagger', 'stiletto', 'daggers']), ('kiếm', ['broadsword', 'crossed-swords', 'sword-slice', 'bloody-sword', 'piercing-sword', 'sword-wound', 'two-handed-sword', 'zeus-sword', 'sword-spin', 'excalibur']),
 ('chém', ['sword-slice', 'sword-wound', 'slash', 'bloody-sword', 'sword-spin', 'axe-swing', 'claw-slashes']), ('trảm', ['sword-slice', 'decapitation', 'slash']),
 ('đâm', ['stiletto', 'pierced-body', 'piercing-sword', 'spear-hook']), ('xuyên', ['pierced-body', 'piercing-sword', 'arrowed', 'spear-feather']),
 ('nhảy', ['leap', 'jump-across', 'falling-blade', 'boot-stomp']), ('rơi', ['falling-blade', 'meteor-impact', 'falling']), ('nhát', ['sword-slice', 'slash']),
 ('đập', ['ground-impact', 'hammer-drop', 'boot-stomp', 'earth-crack', 'fist']), ('nện', ['hammer-drop', 'ground-impact']), ('địa chấn', ['earth-crack', 'quake-stomp', 'earth-spit', 'ground-impact']),
 ('đất', ['earth-crack', 'stone-pile', 'rock', 'earth-spit', 'stone-sphere']), ('đá', ['stone-pile', 'rock', 'stone-sphere', 'stone-block', 'rolling-boulder', 'boulder-dash']),
 ('chấn', ['shockwave', 'quake-stomp', 'boot-stomp', 'sonic-boom']), ('sóng', ['shockwave', 'wave-crest', 'big-wave', 'sonic-boom']), ('thuỷ|thủy', ['water-splash', 'wave-crest', 'big-wave', 'water-drop', 'drop', 'droplet-splash']), ('nước', ['water-drop', 'water-splash', 'big-wave']),
 ('ánh sáng', ['sunbeams', 'sun', 'holy-symbol', 'sun-radiations', 'light-bulb', 'aura']), ('thánh', ['holy-symbol', 'holy-grail', 'angel-wings', 'sunbeams', 'halo', 'aura', 'holy-hand-grenade']), ('mặt trời', ['sun', 'sun-radiations', 'sunrise', 'sunbeams']), ('bình minh', ['sunrise', 'sun']),
 ('thiên thần', ['angel-wings', 'angel-outfit', 'halo']), ('cánh', ['angel-wings', 'feathered-wing', 'wing-cloak']), ('lông vũ', ['feather', 'feathered-wing']), ('phúc lành', ['halo', 'aura', 'holy-grail']),
 ('chữa lành', ['healing', 'heart-plus', 'health-increase', 'health-normal']), ('hồi', ['health-increase', 'heart-plus', 'healing']), ('máu', ['bleeding-wound', 'drop', 'blood', 'vampire-dracula', 'heart-drop']), ('hút', ['vampire-dracula', 'heart-drop']),
 ('tim', ['heart-armor', 'heart-tower', 'beating-heart', 'heart-plus']), ('bất tử', ['angel-outfit', 'resurrect', 'life-in-the-balance']),
 ('cuồng nộ', ['enrage', 'berserker-rage', 'screaming', 'angry-eyes']), ('nộ', ['enrage', 'angry-eyes', 'screaming']), ('hô', ['shouting', 'screaming', 'war-axe']), ('găm|gầm', ['shouting', 'roar']), ('chiến', ['crossed-swords', 'swords-emblem', 'battle-gear']),
 ('tinh tú', ['star-swirl', 'orbital', 'star-formation', 'constellation', 'galaxy']), ('sao', ['star-swirl', 'falling-star', 'shooting-star', 'star-struck', 'orbital', 'star-formation']), ('thiên thạch', ['meteor-impact', 'burning-meteor']), ('aether', ['crystal-growth', 'star-swirl', 'magic-swirl', 'orbital', 'crystal-wand', 'energy-sphere']),
 ('cầu', ['energy-sphere', 'crystal-ball', 'orb-direction', 'magic-swirl']), ('tia', ['laser-blast', 'beam-wake', 'sun-radiations', 'fire-ray']), ('phép', ['magic-swirl', 'magic-palm', 'spell-book', 'crystal-wand']),
 ('trận', ['magic-circle', 'pentacle', 'rune-stone', 'glyph']), ('ấn', ['rune-stone', 'glyph', 'magic-circle']), ('triệu hồi', ['magic-portal', 'spectre', 'summon']), ('linh', ['spectre', 'ghost', 'wisp']), ('hồn', ['spectre', 'ghost', 'haunting']),
 ('chống', ['muscle-up', 'biceps', 'strong']), ('sức', ['muscle-up', 'biceps', 'fist']), ('thép', ['anvil-impact', 'iron-mask', 'steel-claws', 'metal-bar']), ('sắt', ['iron-mask', 'anvil-impact']),
 ('choáng', ['knockout', 'dizzy', 'stars-stack']), ('xung phong', ['charging-bull', 'sprint', 'run']), ('cháy', ['sprint', 'run', 'running-ninja']), ('bước', ['boot-prints', 'footprint', 'sprint']), ('né', ['dodging', 'dodge', 'sidestep']),
 ('mã', ['horse-head', 'horseshoe']), ('rồng', ['dragon-head', 'dragon-breath', 'dragon-spiral', 'wyvern']), ('mắt', ['eye-target', 'all-seeing-eye', 'evil-eye', 'eye-shield']), ('nhãn', ['eye-target', 'all-seeing-eye']),
 ('vũ điệu', ['dancing-blade', 'sword-spin', 'spinning-blades']), ('trên không', ['jump-across', 'leap', 'wing-cloak']),
]
SUB = {'fortress': ['locked-fortress', 'military-fort', 'hill-fort'], 'oath': ['scroll-quill'], 'amulet': ['gem-pendant'], 'javelin': ['thrown-spear'],
 'magma': ['lava'], 'frost-emblem': ['frostfire'], 'mist': ['fog'], 'lightning-bolt': ['bolt-spell-cast', 'arcing-bolt'], 'bear-trap': ['mantrap', 'sinking-trap'],
 'excalibur': ['saber-slash'], 'slash': ['quick-slash', 'saber-slash', 'serrated-slash', 'crossed-slashes'], 'leap': ['leapfrog'], 'falling-blade': ['falling-star', 'falling-boulder'],
 'ground-impact': ['impact-point'], 'rolling-boulder': ['falling-boulder', 'falling-rocks'], 'shockwave': ['shield-echoes', 'circle-sparks'], 'halo': ['spiked-halo'],
 'beating-heart': ['heart-tower'], 'resurrect': ['ghost-ally'], 'berserker-rage': ['enrage'], 'roar': ['shouting'], 'constellation': ['star-formation'],
 'shooting-star': ['falling-star'], 'energy-sphere': ['holosphere'], 'magic-circle': ['circle-sparks'], 'glyph': ['rune-stone', 'zigzag-hieroglyph'], 'wisp': ['floating-ghost'],
 'dizzy': ['knocked-out-stars']}
K.append(('ma', ['spectre', 'ghost', 'floating-ghost']))
K += [('cắt', ['serrated-slash', 'cut-palm']), ('lạnh', ['frozen-orb', 'snowflake-2', 'ice-cube']), ('da', ['leather-armor', 'leather-vest']),
      ('lăng kính', ['prism', 'crystal-shine']), ('nhân từ', ['healing', 'heart-plus', 'crowned-heart']), ('rune', ['rune-stone', 'zigzag-hieroglyph']),
      ('lưới', ['fishing-net']), ('trống', ['drum']), ('liên kết', ['linked-rings', 'chained-heart']), ('tập trung', ['meditation', 'third-eye']),
      ('thợ săn', ['hunting-horn']), ('dây chuyền', ['chain-lightning', 'linked-rings']), ('ngân hà', ['vortex', 'star-formation']),
      ('vua', ['crown', 'crowned-heart']), ('gương', ['mirror-mirror']), ('pha lê', ['crystal-cluster', 'crystal-bars']), ('thần', ['third-eye', 'spiked-halo']),
      ('nỏ', ['crossbow', 'high-shot']), ('bão', ['lightning-storm', 'tornado']), ('khói', ['smoke-bomb', 'smoking-orb']),
      ('golem', ['golem-head', 'stone-golem', 'rock-golem']), ('cổng', ['magic-portal', 'portal']), ('tượng', ['totem-head', 'stone-bust']),
      ('mặt nạ', ['skull-mask']), ('hơi thở', ['lungs', 'dragon-breath'])]
K = [(kw, [x for c in lst for x in SUB.get(c, [c])]) for kw, lst in K]
ELEMENT = {'fire': ['flame', 'fire', 'burning-embers', 'fire-wave', 'fire-ring', 'fire-dash', 'frostfire', 'lava', 'volcano', 'campfire'], 'water': ['water-drop', 'drop', 'droplet-splash', 'big-wave', 'wave-crest', 'water-splash', 'fog', 'bubbles', 'snowflake-2'], 'wood': ['oak-leaf', 'leaf-swirl', 'vine-whip', 'sprout', 'falling-leaf', 'venus-flytrap', 'thorny-vine', 'tree-branch', 'pine-tree', 'mushroom-gills'],
           'metal': ['anvil', 'metal-bar', 'gear-hammer', 'anvil-impact', 'iron-mask', 'steel-claws', 'saber-slash', 'crossed-slashes'], 'earth': ['rock', 'stone-pile', 'mountains', 'falling-rocks', 'falling-boulder', 'stone-sphere', 'boulder-dash', 'stone-block'], 'light': ['sun', 'sunbeams', 'spiked-halo', 'sun-radiations', 'sunrise', 'holy-symbol', 'angel-wings', 'star-formation'], 'dark': ['moon', 'dark-squad', 'death-skull', 'crescent-blade', 'evil-eye', 'night-sky', 'floating-ghost', 'spectre', 'ghost'], 'none': ['sparkles', 'magic-swirl']}
PASSIVE = ['shield-reflect', 'armor-upgrade', 'strong', 'boot-prints', 'focused-lightning', 'cut-palm', 'aura', 'heart-tower', 'gem-pendant', 'rune-stone', 'stone-tablet', 'upgrade', 'muscle-up', 'biceps', 'heart-armor', 'lungs', 'brain', 'sprint', 'fist', 'sparkles', 'aura', 'rune-stone', 'gem-pendant', 'feather', 'light-backpack', 'hourglass', 'stopwatch', 'eye-target', 'beast-eye', 'sixth-sense', 'meditation', 'body-balance', 'cut-palm', 'armor-upgrade', 'skills']
def ok(n): return n in files
rows = json.load(open(S + '/skills.json'))
used = collections.defaultdict(set)
result = {}
missing_kw = collections.Counter()
for r in rows:
    key = r['class'] + ':' + r['id']
    if key in result:
        continue
    name = r['name'].lower()
    parts = [p.strip() for p in name.split('·')]
    order = parts[::-1] if len(parts) > 1 else parts
    cands = []
    for part in order:
        words = ' ' + part.replace(',', ' ') + ' '
        hits = []
        for kw, lst in K:
            for alt in kw.split('|'):
                if (' ' + alt + ' ') in words:
                    hits.append((len(alt), [c for c in lst if ok(c)]))
        # Từ khoá dài/cụ thể hơn được ưu tiên ("thiên thạch" trước "lửa").
        for _, lst in sorted(hits, key=lambda h: -h[0]):
            cands += lst
    if r['kind'] == 'passive':
        cands += [c for c in PASSIVE if ok(c)]
    cands += [c for c in ELEMENT.get(r['element'], ELEMENT['none']) if ok(c)]
    pick = next((c for c in cands if c not in used[r['class']]), cands[0] if cands else 'sparkles')
    used[r['class']].add(pick)
    result[key] = {'glyph': pick, 'element': r['element'], 'kind': r['kind'], 'name': r['name']}
json.dump(result, open(S + '/icon_map.json', 'w'), ensure_ascii=False, indent=1)
c = collections.Counter(v['glyph'] for v in result.values())
dup = sum(len(v) for v in []);
per = collections.defaultdict(collections.Counter)
for k, v in result.items(): per[k.split(':')[0]][v['glyph']] += 1
print('dupes per class', {c: sum(n - 1 for n in cnt.values() if n > 1) for c, cnt in per.items()})
print(len(result), 'unique glyphs', len(c), c.most_common(8))
bad = [k for v in K for k in v[1] if not ok(k)]
print('missing names', len(bad), bad[:40])
