#!/usr/bin/env python3
"""Nội dung App Store / Google Play cho mọi bản, 7 ngôn ngữ. Sửa chữ ở đây rồi chạy lại:
    py -I -X utf8 tools/store_text.py      → ghi docs/store/<ngôn ngữ>.md và báo chỗ nào quá dài."""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "docs/store"
NAME = "Chronicles of Aether"
LIMIT = {"subtitle": 30, "promo": 170, "keywords": 100, "short": 80, "event": 30, "event_short": 50, "event_long": 120}
VERSIONS = ["1.1", "1.2", "1.3", "1.4", "1.5", "2.0", "2.1", "2.2", "2.3", "2.4", "2.5"]
# subtitle, promo, keywords, short (Google Play), body, rồi mỗi bản: (tên sự kiện, câu ngắn, câu dài, có gì mới)
T = {
"vi": dict(subtitle="Nhập vai thắp lại Hải Đăng", promo="Hải Đăng đã tắt, Sương Mực đang tràn về. Chọn một trong ba người hùng, học Chiến Kỹ và đi tìm ngọn lửa đã mất. Chơi được cả khi không có mạng.",
 keywords="nhập vai,rpg,offline,phiêu lưu,hầm ngục,hành động,kiếm hiệp,phép thuật,cốt truyện,boss",
 short="Nhập vai hành động offline: thắp lại Hải Đăng, xua tan Sương Mực.",
 body=["Ngọn Hải Đăng giữ cho thế giới sáng suốt bao đời nay vừa tắt. Sương Mực tràn qua rừng, bờ biển và đầm lầy. Bạn tỉnh dậy bên Làng Lam Vụ, và ngọn lửa đang chờ người mang nó về.",
 "BA NGƯỜI HÙNG\n• Lữ Khách Bóng Lam: nhanh, áp sát, chí mạng\n• Hiệp Sĩ Aether: chống chịu, phá giáp\n• Pháp Sư Hải Đăng: lửa, băng và tia Aether từ xa",
 "CHIẾN ĐẤU THEO CÁCH CỦA BẠN\n• Phối hợp nguyên tố để tạo phản ứng mạnh\n• Học Chiến Kỹ, rèn vũ khí, giám định trang bị\n• Đối mặt trùm có đòn đánh riêng",
 "THẾ GIỚI ĐỂ KHÁM PHÁ\n• Ba chương truyện với nhiều nhiệm vụ phụ\n• Ba hầm ngục và Rạn Nứt Aether thay đổi mỗi lần vào\n• Nâng cấp ngôi làng của bạn",
 "Chơi được khi không có mạng. Không quảng cáo. Có thể lưu tiến độ lên mây nếu muốn."],
 v=[("Hành Trình Mùa đầu tiên","50 cấp phần thưởng mùa, hoàn toàn miễn phí","Làm nhiệm vụ ngày và tuần để lên cấp mùa, thử Rạn Nứt Tuần với luật chơi mới và leo bảng xếp hạng.","• Hành Trình Mùa: 50 cấp phần thưởng\n• Rạn Nứt Tuần: mỗi tuần một bộ luật mới\n• Bảng xếp hạng và trang trí nhân vật\n• Sự kiện cuối tuần và lễ hội tặng thêm EXP, vàng"),
 ("Rừng Nấm & Đỉnh Tinh Tú","Hai chương mới và một người hùng mới","Theo bào tử phương bắc tới Rừng Nấm Phát Quang, leo Đỉnh Tinh Tú và chơi Cung Thủ Lam Vụ.","• Chương 4 và 5: Rừng Nấm Phát Quang, Đỉnh Tinh Tú\n• Người hùng mới: Cung Thủ Lam Vụ\n• Hai hầm ngục mới\n• Cấp tối đa tăng lên 55"),
 ("Tháp Aether mở cửa","Bạn leo được bao nhiêu tầng?","Leo Tháp Aether, thử hầm ngục Tinh Anh và đấu với bóng ma của người chơi khác.","• Tháp Aether: thử thách leo tầng\n• Độ khó Tinh Anh cho hầm ngục\n• Đấu Bóng Ma với đội hình của người chơi khác"),
 ("Gió Bấc và Hải Tặc","Tuyết trắng, cờ đen và một chiến binh mới","Băng qua Đồng Tuyết Gió Bấc, ra khơi tới Quần Đảo Hải Tặc và chơi Cuồng Chiến Đất Nung.","• Chương 6 và 7: Đồng Tuyết Gió Bấc, Quần Đảo Hải Tặc\n• Người hùng mới: Cuồng Chiến Đất Nung\n• Bến tàu và các chuyến thám hiểm\n• Cấp tối đa tăng lên 70"),
 ("Đêm Ác Mộng","Hầm ngục khó nhất từ trước tới nay","Vào hầm ngục độ khó Ác Mộng, rèn trang bị bậc UR và hoàn thiện sổ sưu tầm.","• Độ khó Ác Mộng\n• Rèn trang bị bậc UR\n• Sổ sưu tầm cho thêm chỉ số"),
 ("Hồi kết của Hải Đăng","Con rồng cuối cùng đang thức giấc","Qua Cổng Sao tới Thánh Điện Nhật Nguyệt và Cao Nguyên Rồng Ngủ để thắp lại Hải Đăng.","• Chương 8 và 9: hồi kết của câu chuyện\n• Thánh Điện Nhật Nguyệt và Cao Nguyên Rồng Ngủ\n• Hai hầm ngục mới\n• Cấp tối đa tăng lên 100"),
 ("Liên Trảm Thủ Lĩnh","Các trùm nối tiếp nhau, bạn trụ được mấy bậc?","Đấu liền một mạch với các thủ lĩnh, phá kỷ lục thời gian và lên Cấp Sao sau cấp 100.","• Liên Trảm Thủ Lĩnh: 20 bậc, đua thời gian\n• Cấp Sao: tiếp tục mạnh lên sau cấp 100\n• Quà tuần và danh hiệu mới"),
 ("Sa Mạc Gương Vỡ","Cát đã hóa thành gương. Đừng nhìn quá lâu.","Cưỡi rồng Ignaros tới vùng đất mới, xoay ba lăng kính và đối mặt Nữ Hoàng Gương Zahira.","• Chương 10: Sa Mạc Gương Vỡ\n• Trùm mới: Nữ Hoàng Gương Zahira\n• Hầm ngục mới: Hầm Lăng Kính\n• Sáu loại quái, một ủy thác và nhiều kho báu mới"),
 ("Thú Đồng Hành","11 người bạn nhỏ đang chờ bạn trong thế giới","Tìm thú hoang ở từng vùng, cho ăn món chúng thích và chọn một con đi cùng bạn.","• 11 thú đồng hành, mỗi vùng một con\n• Cho ăn mỗi ngày để tăng Độ thân\n• Mỗi con một tài lẻ: tha đồ, đánh hơi kho báu, câu thêm cá…"),
 ("Vực Thẳm","Hồi kết của Nyx. Bạn có mở cửa không?","Bước qua khe nứt, thắp ba ngọn đèn và gặp Nyx dưới Hải Đăng Ngược trong chương cuối.","• Chương 11: Vực Thẳm, hồi kết của Nyx\n• Đấu với chính cái bóng của bạn\n• Hầm ngục mới: Hầm Ký Ức\n• Bảy loại quái, một ủy thác và nhiều kho báu mới"),
 ("Khế Ước Vực Thẳm","Tự chọn thử thách, đấu lại mười trùm vùng","Ký khế ước với Nyx, tự đặt điều khoản bất lợi rồi đánh bại bóng của mười trùm để lấy thưởng lớn hơn.","• Khế Ước Vực Thẳm: đấu lại mười trùm vùng\n• Tám điều khoản bất lợi do bạn tự chọn\n• Trùm của tuần, mốc quà và danh hiệu mới")]),
"en": dict(subtitle="Relight the lost Lighthouse", promo="The Lighthouse has gone dark and the Ink Mist is rising. Choose one of three heroes, master martial arts and bring back the flame. Plays offline.",
 keywords="rpg,offline,action,adventure,dungeon,fantasy,story,boss,knight,mage,rogue,quest,loot,magic",
 short="Offline action RPG: relight the Lighthouse and drive back the Ink Mist.",
 body=["The Lighthouse that kept the world bright for ages has gone out. Ink Mist creeps over forest, coast and swamp. You wake near Mistvale Village, and the flame is waiting for someone to carry it home.",
 "THREE HEROES\n• Bluemist Wanderer: fast, close range, critical hits\n• Aether Knight: sturdy, breaks armor\n• Lighthouse Mage: fire, ice and Aether beams from afar",
 "FIGHT YOUR WAY\n• Combine elements to set off powerful reactions\n• Learn martial arts, forge weapons, appraise gear\n• Face bosses with attacks of their own",
 "A WORLD TO EXPLORE\n• Three story chapters and plenty of side quests\n• Three dungeons, plus the Aether Rift that changes every run\n• Upgrade your own village",
 "Playable without a connection. No ads. Optional cloud save."],
 v=[("Your First Season Journey","50 levels of season rewards, all free","Clear daily and weekly missions, try the Weekly Rift with fresh rules and climb the leaderboard.","• Season Journey: 50 reward levels\n• Weekly Rift: a new set of rules every week\n• Leaderboards and cosmetics\n• Weekend and holiday events with bonus EXP and gold"),
 ("Glowcap Woods & Starfall Peak","Two new chapters and a new hero","Follow the spores north to Glowcap Woods, climb Starfall Peak and play as the Mistvale Ranger.","• Chapters 4 and 5: Glowcap Woods and Starfall Peak\n• New hero: Mistvale Ranger\n• Two new dungeons\n• Level cap raised to 55"),
 ("The Aether Spire Opens","How many floors can you climb?","Climb the Aether Spire, take on Elite dungeons and duel the ghosts of other players.","• Aether Spire: a floor-by-floor challenge\n• Elite difficulty for dungeons\n• Ghost Duel against other players' builds"),
 ("Northwind & Pirates","White snow, black flags and a new fighter","Cross the Northwind Snowfields, sail to the Pirate Isles and play as the Terracotta Berserker.","• Chapters 6 and 7: Northwind Snowfields and Pirate Isles\n• New hero: Terracotta Berserker\n• A village dock with expeditions\n• Level cap raised to 70"),
 ("Nightmare Nights","The hardest dungeons so far","Enter dungeons on Nightmare difficulty, craft UR gear and complete your codex.","• Nightmare difficulty\n• Craft UR gear\n• Codex entries now grant bonuses"),
 ("The Lighthouse Finale","The last dragon is waking","Step through the Star Gate to the Sun & Moon Sanctum and the Sleeping Dragon Highlands.","• Chapters 8 and 9: the end of the story\n• Sun & Moon Sanctum and Sleeping Dragon Highlands\n• Two new dungeons\n• Level cap raised to 100"),
 ("Boss Rush","Boss after boss. How many tiers can you clear?","Fight the bosses back to back, beat your best time and earn Star Levels beyond level 100.","• Boss Rush: 20 tiers against the clock\n• Star Levels: keep growing after level 100\n• Weekly rewards and new titles"),
 ("Shattered Mirror Desert","The sand is now glass. Don't stare too long.","Ride the dragon Ignaros to a new land, turn three prisms and face Zahira, the Mirror Queen.","• Chapter 10: the Shattered Mirror Desert\n• New boss: Zahira, the Mirror Queen\n• New dungeon: the Prism Tomb\n• Six new monsters, new bounties and hidden treasure"),
 ("Companions","11 little friends are waiting in the wild","Find wild companions in every region, feed them their favourite food and take one along.","• 11 companions, one in each region\n• Feed them daily to raise your Bond\n• Each has a talent: fetching loot, sniffing out treasure, catching extra fish…"),
 ("The Abyss","The end of Nyx's story. Will you open the door?","Step through the rift, light three lanterns and meet Nyx beneath the Inverted Lighthouse in the final chapter.","• Chapter 11: The Abyss, the end of Nyx's story\n• Fight your own shadow\n• New dungeon: the Memory Vault\n• Seven new foes, new bounties and hidden treasure"),
 ("The Abyss Pact","Set your own rules. Face ten bosses again.","Sign a pact with Nyx, choose your own handicaps and beat the shadows of ten bosses for greater rewards.","• Abyss Pact: fight ten region bosses again\n• Eight handicaps, chosen by you\n• A boss of the week, reward milestones and new titles")]),
"de": dict(subtitle="Entfache den Leuchtturm neu", promo="Der Leuchtturm ist erloschen, der Tintennebel steigt. Wähle einen von drei Helden, lerne Kampfkünste und bring die Flamme zurück. Auch offline spielbar.",
 keywords="rpg,rollenspiel,offline,action,abenteuer,dungeon,fantasy,story,boss,ritter,magier,quest,beute",
 short="Offline-Action-RPG: Entfache den Leuchtturm und vertreibe den Nebel.",
 body=["Der Leuchtturm, der die Welt seit Ewigkeiten erhellte, ist erloschen. Tintennebel kriecht über Wald, Küste und Sumpf. Du erwachst beim Dorf Nebeltal, und die Flamme wartet darauf, heimgebracht zu werden.",
 "DREI HELDEN\n• Blaunebel-Wanderer: schnell, Nahkampf, kritische Treffer\n• Aetherritter: standhaft, bricht Rüstung\n• Leuchtturmmagier: Feuer, Eis und Aether-Strahlen aus der Ferne",
 "KÄMPFE AUF DEINE ART\n• Verbinde Elemente zu starken Reaktionen\n• Lerne Kampfkünste, schmiede Waffen, begutachte Ausrüstung\n• Stell dich Bossen mit eigenen Angriffen",
 "EINE WELT ZUM ENTDECKEN\n• Drei Kapitel und viele Nebenquests\n• Drei Dungeons und der Aether-Riss, der sich jedes Mal ändert\n• Baue dein eigenes Dorf aus",
 "Ohne Verbindung spielbar. Keine Werbung. Cloud-Speicherung auf Wunsch."],
 v=[("Deine erste Saisonreise","50 Stufen Belohnungen, alle kostenlos","Erfülle Tages- und Wochenmissionen, spiele den Wochenriss mit neuen Regeln und steige in der Rangliste auf.","• Saisonreise: 50 Belohnungsstufen\n• Wochenriss: jede Woche neue Regeln\n• Ranglisten und kosmetische Extras\n• Wochenend- und Festtagsevents mit mehr EP und Gold"),
 ("Leuchtpilzwald & Gipfel","Zwei neue Kapitel und ein neuer Held","Folge den Sporen in den Leuchtpilzwald, erklimme den Sternfallgipfel und spiele den Nebeltal-Waldläufer.","• Kapitel 4 und 5: Leuchtpilzwald und Sternfallgipfel\n• Neuer Held: Nebeltal-Waldläufer\n• Zwei neue Dungeons\n• Höchststufe auf 55 erhöht"),
 ("Der Aetherturm öffnet","Wie viele Etagen schaffst du?","Erklimme den Aetherturm, wage dich in Elite-Dungeons und kämpfe gegen die Geister anderer Spieler.","• Aetherturm: Etage für Etage\n• Elite-Schwierigkeit für Dungeons\n• Geisterduell gegen die Helden anderer Spieler"),
 ("Nordwind und Piraten","Weißer Schnee, schwarze Flaggen, neuer Held","Durchquere die Nordwind-Schneefelder, segle zu den Pirateninseln und spiele den Terrakotta-Berserker.","• Kapitel 6 und 7: Nordwind-Schneefelder und Pirateninseln\n• Neuer Held: Terrakotta-Berserker\n• Dorfhafen mit Expeditionen\n• Höchststufe auf 70 erhöht"),
 ("Albtraumnächte","Die bisher schwersten Dungeons","Betritt Dungeons auf Albtraum, stelle UR-Ausrüstung her und vervollständige dein Kompendium.","• Schwierigkeitsgrad Albtraum\n• UR-Ausrüstung herstellen\n• Das Kompendium gewährt jetzt Boni"),
 ("Finale am Leuchtturm","Der letzte Drache erwacht","Reise durch das Sternentor zum Sonne-und-Mond-Heiligtum und ins Hochland des Schlafenden Drachen.","• Kapitel 8 und 9: das Ende der Geschichte\n• Sonne-und-Mond-Heiligtum und Hochland des Schlafenden Drachen\n• Zwei neue Dungeons\n• Höchststufe auf 100 erhöht"),
 ("Bossjagd","Boss auf Boss. Wie viele Ränge schaffst du?","Kämpfe gegen alle Bosse am Stück, schlage deine Bestzeit und steige über Stufe 100 hinaus auf.","• Bossjagd: 20 Ränge gegen die Uhr\n• Sternstufen: nach Stufe 100 weiter wachsen\n• Wochenbelohnungen und neue Titel"),
 ("Wüste der Spiegel","Der Sand ist jetzt Glas. Schau nicht zu lange.","Fliege auf Ignaros in ein neues Land, drehe drei Prismen und stelle dich der Spiegelkönigin Zahira.","• Kapitel 10: Wüste der Zerbrochenen Spiegel\n• Neuer Boss: Zahira, die Spiegelkönigin\n• Neuer Dungeon: das Prismengrab\n• Sechs neue Monster, neue Aufträge und Schätze"),
 ("Gefährten","11 kleine Freunde warten in der Wildnis","Finde Gefährten in jeder Region, füttere sie mit ihrem Lieblingsessen und nimm einen mit.","• 11 Gefährten, einer in jeder Region\n• Füttere sie täglich und stärke eure Bindung\n• Jeder hat ein Talent: Beute holen, Schätze wittern, mehr Fische fangen…"),
 ("Der Abgrund","Das Ende von Nyx' Geschichte","Tritt durch den Riss, entzünde drei Laternen und stelle dich Nyx unter dem Umgekehrten Leuchtturm.","• Kapitel 11: Der Abgrund, das Ende von Nyx' Geschichte\n• Kämpfe gegen deinen eigenen Schatten\n• Neuer Dungeon: das Gedächtnisgewölbe\n• Sieben neue Gegner, Aufträge und Schätze"),
 ("Pakt des Abgrunds","Deine Regeln. Zehn Bosse kehren zurück.","Schließe einen Pakt mit Nyx, wähle deine Nachteile und besiege die Schatten von zehn Bossen.","• Pakt des Abgrunds: zehn Gebietsbosse kehren zurück\n• Acht Nachteile, die du selbst wählst\n• Boss der Woche, Meilensteine und neue Titel")]),
"es": dict(subtitle="Reaviva el Faro perdido", promo="El Faro se ha apagado y la Niebla de Tinta avanza. Elige entre tres héroes, domina las artes marciales y recupera la llama. Se juega sin conexión.",
 keywords="rpg,sin conexion,offline,accion,aventura,mazmorra,fantasia,historia,jefe,caballero,mago,mision",
 short="RPG de acción sin conexión: reaviva el Faro y disipa la Niebla de Tinta.",
 body=["El Faro que iluminó el mundo durante siglos se ha apagado. La Niebla de Tinta cubre el bosque, la costa y el pantano. Despiertas cerca de la Aldea Mistvale, y la llama espera a quien la lleve de vuelta.",
 "TRES HÉROES\n• Errante de Bruma Azul: rápido, cuerpo a cuerpo, críticos\n• Caballero del Aether: resistente, rompe armaduras\n• Mago del Faro: fuego, hielo y rayos de Éter a distancia",
 "LUCHA A TU MANERA\n• Combina elementos para provocar reacciones\n• Aprende artes marciales, forja armas y tasa tu equipo\n• Enfréntate a jefes con ataques propios",
 "UN MUNDO POR EXPLORAR\n• Tres capítulos y muchas misiones secundarias\n• Tres mazmorras y la Grieta de Éter, distinta en cada intento\n• Mejora tu propia aldea",
 "Se juega sin conexión. Sin anuncios. Guardado en la nube opcional."],
 v=[("Tu primer Viaje de Temporada","50 niveles de recompensas, todas gratis","Completa misiones diarias y semanales, prueba la Grieta Semanal y sube en la clasificación.","• Viaje de Temporada: 50 niveles de recompensas\n• Grieta Semanal: reglas nuevas cada semana\n• Clasificaciones y cosméticos\n• Eventos de fin de semana y fiestas con más EXP y oro"),
 ("Bosque Fulgurseta y Pico","Dos capítulos y un héroe nuevos","Sigue las esporas hasta el Bosque Fulgurseta, escala el Pico Estelar y juega con el Guardabosques.","• Capítulos 4 y 5: Bosque Fulgurseta y Pico Estelar\n• Nuevo héroe: Guardabosques de Mistvale\n• Dos mazmorras nuevas\n• Nivel máximo: 55"),
 ("Se abre la Aguja de Éter","¿Cuántos pisos podrás subir?","Sube la Aguja de Éter, supera mazmorras Élite y lucha contra los fantasmas de otros jugadores.","• Aguja de Éter: un reto piso a piso\n• Dificultad Élite en las mazmorras\n• Duelo fantasma contra otros jugadores"),
 ("Cierzo y piratas","Nieve blanca, banderas negras y un héroe","Cruza los Campos Nevados del Cierzo, navega a las Islas Piratas y juega con el Berserker de Terracota.","• Capítulos 6 y 7: Campos Nevados del Cierzo e Islas Piratas\n• Nuevo héroe: Berserker de Terracota\n• Muelle de la aldea con expediciones\n• Nivel máximo: 70"),
 ("Noches de Pesadilla","Las mazmorras más difíciles hasta ahora","Entra en mazmorras en dificultad Pesadilla, fabrica equipo UR y completa tu códice.","• Dificultad Pesadilla\n• Fabrica equipo UR\n• El códice ahora otorga bonificaciones"),
 ("El final del Faro","El último dragón despierta","Cruza la Puerta Estelar hacia el Santuario del Sol y la Luna y el Altiplano del Dragón Dormido.","• Capítulos 8 y 9: el final de la historia\n• Santuario del Sol y la Luna y Altiplano del Dragón Dormido\n• Dos mazmorras nuevas\n• Nivel máximo: 100"),
 ("Asalto de Jefes","Jefe tras jefe. ¿Cuántos rangos superarás?","Lucha contra los jefes uno tras otro, mejora tu tiempo y gana Niveles Estelares tras el nivel 100.","• Asalto de Jefes: 20 rangos contrarreloj\n• Nivel Estelar: sigue creciendo tras el nivel 100\n• Recompensas semanales y títulos nuevos"),
 ("Desierto del Espejo Roto","La arena es cristal. No la mires mucho rato.","Vuela con Ignaros a una tierra nueva, gira tres prismas y enfréntate a Zahira, la Reina Espejo.","• Capítulo 10: el Desierto del Espejo Roto\n• Jefe nuevo: Zahira, la Reina Espejo\n• Mazmorra nueva: la Tumba del Prisma\n• Seis monstruos, encargos y tesoros nuevos"),
 ("Compañeros","11 amiguitos te esperan en la naturaleza","Encuentra compañeros en cada región, dales su comida favorita y llévate a uno contigo.","• 11 compañeros, uno en cada región\n• Aliméntalos cada día para subir el Vínculo\n• Cada uno tiene un talento: traer botín, rastrear tesoros, pescar más…"),
 ("El Abismo","El final de la historia de Nyx","Cruza la grieta, enciende tres faroles y encuentra a Nyx bajo el Faro Invertido en el capítulo final.","• Capítulo 11: El Abismo, el final de Nyx\n• Lucha contra tu propia sombra\n• Nueva mazmorra: la Cripta de la Memoria\n• Siete enemigos, encargos y tesoros nuevos"),
 ("El Pacto del Abismo","Tus reglas. Diez jefes regresan.","Firma un pacto con Nyx, elige tus desventajas y vence a las sombras de diez jefes por más recompensas.","• Pacto del Abismo: vuelve a luchar contra diez jefes\n• Ocho desventajas que eliges tú\n• Jefe de la semana, metas con recompensa y nuevos títulos")]),
"fr": dict(subtitle="Rallumez le Phare perdu", promo="Le Phare s'est éteint et la Brume d'Encre avance. Choisissez parmi trois héros, maîtrisez les arts martiaux et ramenez la flamme. Jouable hors ligne.",
 keywords="rpg,hors ligne,offline,action,aventure,donjon,fantasy,histoire,boss,chevalier,mage,quete,butin",
 short="RPG d'action hors ligne : rallumez le Phare et chassez la Brume d'Encre.",
 body=["Le Phare qui éclairait le monde depuis des siècles s'est éteint. La Brume d'Encre gagne la forêt, la côte et le marais. Vous vous réveillez près du Village de Valbrume, et la flamme attend qu'on la ramène.",
 "TROIS HÉROS\n• Vagabond de Brume Bleue : rapide, corps à corps, coups critiques\n• Chevalier d'Aether : solide, brise les armures\n• Mage du Phare : feu, glace et rayons d'Éther à distance",
 "COMBATTEZ À VOTRE FAÇON\n• Combinez les éléments pour déclencher des réactions\n• Apprenez des arts martiaux, forgez des armes, expertisez votre équipement\n• Affrontez des boss aux attaques uniques",
 "UN MONDE À EXPLORER\n• Trois chapitres et de nombreuses quêtes annexes\n• Trois donjons et la Faille d'Éther, différente à chaque visite\n• Améliorez votre propre village",
 "Jouable sans connexion. Sans publicité. Sauvegarde en ligne facultative."],
 v=[("Votre 1er Voyage de saison","50 niveaux de récompenses, tous gratuits","Accomplissez des missions, essayez la Faille hebdomadaire et grimpez dans le classement.","• Voyage de saison : 50 niveaux de récompenses\n• Faille hebdomadaire : de nouvelles règles chaque semaine\n• Classements et objets cosmétiques\n• Événements du week-end et des fêtes : EXP et or en plus"),
 ("Bois de Luminelle et Pic","Deux chapitres et un héros inédits","Suivez les spores au Bois de Luminelle, gravissez le Pic des Étoiles et jouez le Rôdeur de Valbrume.","• Chapitres 4 et 5 : Bois de Luminelle et Pic des Étoiles\n• Nouveau héros : Rôdeur de Valbrume\n• Deux nouveaux donjons\n• Niveau maximum : 55"),
 ("La Flèche d'Éther s'ouvre","Combien d'étages gravirez-vous ?","Gravissez la Flèche d'Éther, bravez les donjons Élite et affrontez les fantômes d'autres joueurs.","• Flèche d'Éther : un défi étage par étage\n• Difficulté Élite pour les donjons\n• Duel fantôme contre d'autres joueurs"),
 ("La Bise et les pirates","Neige, drapeaux noirs et nouveau héros","Traversez les Champs de Neige de la Bise, voguez vers les Îles Pirates et jouez le Berserker.","• Chapitres 6 et 7 : Champs de Neige de la Bise et Îles Pirates\n• Nouveau héros : Berserker de Terre Cuite\n• Un quai au village et des expéditions\n• Niveau maximum : 70"),
 ("Nuits de Cauchemar","Les donjons les plus durs à ce jour","Entrez dans les donjons en Cauchemar, fabriquez de l'équipement UR et complétez votre codex.","• Difficulté Cauchemar\n• Fabrication d'équipement UR\n• Le codex accorde désormais des bonus"),
 ("Le final du Phare","Le dernier dragon s'éveille","Par la Porte des Étoiles, rejoignez le Sanctuaire puis les Hautes-Terres du Dragon Endormi.","• Chapitres 8 et 9 : la fin de l'histoire\n• Sanctuaire du Soleil et de la Lune, Hautes-Terres du Dragon Endormi\n• Deux nouveaux donjons\n• Niveau maximum : 100"),
 ("Assaut des Boss","Boss après boss. Combien de rangs ?","Affrontez les boss à la suite, battez votre record et gagnez des niveaux stellaires après le 100.","• Assaut des Boss : 20 rangs contre la montre\n• Niveau stellaire : progressez après le niveau 100\n• Récompenses hebdo et nouveaux titres"),
 ("Désert du Miroir Brisé","Le sable est devenu verre. Détournez les yeux.","Volez avec Ignaros vers une terre nouvelle, tournez trois prismes et affrontez Zahira.","• Chapitre 10 : le Désert du Miroir Brisé\n• Nouveau boss : Zahira, la Reine des Miroirs\n• Nouveau donjon : le Tombeau du Prisme\n• Six monstres, des contrats et des trésors inédits"),
 ("Compagnons","11 petits amis vous attendent dans la nature","Trouvez un compagnon dans chaque région, donnez-lui son plat préféré et emmenez-le avec vous.","• 11 compagnons, un par région\n• Nourrissez-les chaque jour pour renforcer le Lien\n• Chacun a un talent : rapporter le butin, flairer les trésors, mieux pêcher…"),
 ("L'Abîme","La fin de l'histoire de Nyx","Franchissez la faille, allumez trois lanternes et retrouvez Nyx sous le Phare Inversé.","• Chapitre 11 : L'Abîme, la fin de l'histoire de Nyx\n• Affrontez votre propre ombre\n• Nouveau donjon : le Caveau des Souvenirs\n• Sept ennemis, des contrats et des trésors inédits"),
 ("Le Pacte de l'Abîme","Vos règles. Dix boss reviennent.","Signez un pacte avec Nyx, choisissez vos handicaps et battez les ombres de dix boss.","• Pacte de l'Abîme : affrontez à nouveau dix boss\n• Huit handicaps, choisis par vous\n• Boss de la semaine, paliers de récompense et nouveaux titres")]),
"id": dict(subtitle="Nyalakan lagi Mercusuar", promo="Mercusuar padam dan Kabut Tinta merayap naik. Pilih satu dari tiga pahlawan, kuasai jurus dan bawa pulang apinya. Bisa dimainkan offline.",
 keywords="rpg,offline,aksi,petualangan,dungeon,fantasi,cerita,bos,ksatria,penyihir,misi,sihir,game",
 short="RPG aksi offline: nyalakan Mercusuar dan usir Kabut Tinta.",
 body=["Mercusuar yang menerangi dunia sejak dahulu kini padam. Kabut Tinta merayap ke hutan, pesisir dan rawa. Kamu terbangun di dekat Desa Mistvale, dan api itu menunggu seseorang membawanya pulang.",
 "TIGA PAHLAWAN\n• Pengembara Kabut Biru: gesit, jarak dekat, serangan kritis\n• Ksatria Aether: tangguh, penghancur zirah\n• Penyihir Mercusuar: api, es dan sinar Aether dari jauh",
 "BERTARUNG DENGAN CARAMU\n• Padukan elemen untuk memicu reaksi kuat\n• Pelajari jurus, tempa senjata, taksir perlengkapan\n• Hadapi bos dengan serangan khasnya",
 "DUNIA UNTUK DIJELAJAHI\n• Tiga bab cerita dan banyak misi sampingan\n• Tiga dungeon dan Retakan Aether yang selalu berubah\n• Tingkatkan desamu sendiri",
 "Bisa dimainkan tanpa koneksi. Tanpa iklan. Simpan ke cloud bila mau."],
 v=[("Perjalanan Musim Pertama","50 tingkat hadiah musim, semuanya gratis","Selesaikan misi harian dan mingguan, coba Retakan Mingguan dan naiki papan peringkat.","• Perjalanan Musim: 50 tingkat hadiah\n• Retakan Mingguan: aturan baru setiap minggu\n• Papan peringkat dan kosmetik\n• Event akhir pekan dan hari raya dengan bonus EXP dan emas"),
 ("Hutan Jamur & Puncak","Dua bab baru dan pahlawan baru","Ikuti spora ke Hutan Jamur Bercahaya, daki Puncak Bintang Jatuh dan mainkan Pemanah Mistvale.","• Bab 4 dan 5: Hutan Jamur Bercahaya dan Puncak Bintang Jatuh\n• Pahlawan baru: Pemanah Mistvale\n• Dua dungeon baru\n• Level maksimum naik ke 55"),
 ("Menara Aether Dibuka","Berapa lantai yang bisa kamu daki?","Daki Menara Aether, taklukkan dungeon Elite dan lawan hantu pemain lain.","• Menara Aether: tantangan lantai demi lantai\n• Tingkat kesulitan Elite untuk dungeon\n• Duel Hantu melawan pemain lain"),
 ("Angin Utara & Bajak Laut","Salju putih, bendera hitam, petarung baru","Seberangi Padang Salju Angin Utara, berlayar ke Kepulauan Bajak Laut, mainkan Berserker Terakota.","• Bab 6 dan 7: Padang Salju Angin Utara dan Kepulauan Bajak Laut\n• Pahlawan baru: Berserker Terakota\n• Dermaga desa dengan ekspedisi\n• Level maksimum naik ke 70"),
 ("Malam Mimpi Buruk","Dungeon tersulit sejauh ini","Masuki dungeon tingkat Mimpi Buruk, buat perlengkapan UR dan lengkapi kodeksmu.","• Tingkat kesulitan Mimpi Buruk\n• Buat perlengkapan UR\n• Kodeks kini memberi bonus"),
 ("Akhir Kisah Mercusuar","Naga terakhir mulai terbangun","Lewati Gerbang Bintang menuju Kuil Suci Matahari & Bulan dan Dataran Tinggi Naga Tidur.","• Bab 8 dan 9: akhir cerita\n• Kuil Suci Matahari & Bulan dan Dataran Tinggi Naga Tidur\n• Dua dungeon baru\n• Level maksimum naik ke 100"),
 ("Serbuan Bos","Bos demi bos. Berapa tingkat kamu sanggup?","Lawan para bos tanpa henti, pecahkan rekor waktumu, dan raih Level Bintang setelah level 100.","• Serbuan Bos: 20 tingkat melawan waktu\n• Level Bintang: terus berkembang setelah level 100\n• Hadiah mingguan dan gelar baru"),
 ("Gurun Cermin Pecah","Pasirnya kini kaca. Jangan menatap terlalu lama.","Terbang bersama Ignaros ke negeri baru, putar tiga prisma, dan hadapi Zahira, Ratu Cermin.","• Bab 10: Gurun Cermin Pecah\n• Bos baru: Zahira, Ratu Cermin\n• Dungeon baru: Makam Prisma\n• Enam monster, misi buruan, dan harta baru"),
 ("Sahabat Hewan","11 teman kecil menunggumu di alam liar","Temukan hewan di tiap wilayah, beri makanan kesukaannya, dan ajak satu berpetualang.","• 11 sahabat hewan, satu di tiap wilayah\n• Beri makan tiap hari untuk menaikkan Ikatan\n• Masing-masing punya bakat: mengambil barang, mengendus harta, menangkap ikan…"),
 ("Jurang Kelam","Akhir kisah Nyx","Masuki celah, nyalakan tiga lentera, dan temui Nyx di bawah Mercusuar Terbalik di bab terakhir.","• Bab 11: Jurang Kelam, akhir kisah Nyx\n• Lawan bayanganmu sendiri\n• Dungeon baru: Ruang Kenangan\n• Tujuh musuh, misi buruan, dan harta baru"),
 ("Perjanjian Jurang","Aturanmu sendiri. Sepuluh bos kembali.","Buat perjanjian dengan Nyx, pilih syarat yang merugikanmu, dan kalahkan bayangan sepuluh bos.","• Perjanjian Jurang: lawan lagi sepuluh bos wilayah\n• Delapan syarat yang kamu pilih sendiri\n• Bos mingguan, hadiah bertahap, dan gelar baru")]),
"pt_BR": dict(subtitle="Reacenda o Farol perdido", promo="O Farol se apagou e a Névoa de Tinta avança. Escolha entre três heróis, domine artes marciais e traga a chama de volta. Dá para jogar offline.",
 keywords="rpg,offline,acao,aventura,masmorra,fantasia,historia,chefe,cavaleiro,mago,missao,magia,jogo",
 short="RPG de ação offline: reacenda o Farol e afaste a Névoa de Tinta.",
 body=["O Farol que iluminou o mundo por eras se apagou. A Névoa de Tinta cobre a floresta, a costa e o pântano. Você acorda perto da Vila do Vale Brumoso, e a chama espera por quem a leve para casa.",
 "TRÊS HERÓIS\n• Andarilho da Névoa Azul: rápido, corpo a corpo, críticos\n• Cavaleiro de Aether: resistente, quebra armaduras\n• Mago do Farol: fogo, gelo e raios de Éter à distância",
 "LUTE DO SEU JEITO\n• Combine elementos para causar reações\n• Aprenda artes marciais, forje armas e avalie equipamentos\n• Enfrente chefes com ataques próprios",
 "UM MUNDO PARA EXPLORAR\n• Três capítulos e muitas missões secundárias\n• Três masmorras e a Fenda de Éter, diferente a cada visita\n• Melhore a sua própria vila",
 "Jogue sem conexão. Sem anúncios. Salvamento na nuvem opcional."],
 v=[("Sua 1ª Jornada da Temporada","50 níveis de recompensas, todas grátis","Complete missões diárias e semanais, encare a Fenda Semanal e suba no ranking.","• Jornada da Temporada: 50 níveis de recompensas\n• Fenda Semanal: regras novas toda semana\n• Rankings e cosméticos\n• Eventos de fim de semana e festas com mais EXP e ouro"),
 ("Bosque Lumicogumelo e Pico","Dois capítulos e um herói novos","Siga os esporos ao Bosque Lumicogumelo, escale o Pico da Estrela Cadente e jogue com o Patrulheiro.","• Capítulos 4 e 5: Bosque Lumicogumelo e Pico da Estrela Cadente\n• Novo herói: Patrulheiro do Vale Brumoso\n• Duas novas masmorras\n• Nível máximo: 55"),
 ("A Torre de Éter abre","Quantos andares você consegue subir?","Suba a Torre de Éter, encare masmorras de Elite e duele com fantasmas de outros jogadores.","• Torre de Éter: um desafio andar por andar\n• Dificuldade Elite nas masmorras\n• Duelo fantasma contra outros jogadores"),
 ("Vento Norte e Piratas","Neve branca, bandeiras negras e novo herói","Cruze os Campos Nevados do Vento Norte, navegue às Ilhas Piratas e jogue com o Berserker.","• Capítulos 6 e 7: Campos Nevados do Vento Norte e Ilhas Piratas\n• Novo herói: Berserker de Terracota\n• Cais da vila com expedições\n• Nível máximo: 70"),
 ("Noites de Pesadelo","As masmorras mais difíceis até agora","Entre em masmorras no Pesadelo, crie equipamentos UR e complete seu códice.","• Dificuldade Pesadelo\n• Crie equipamentos UR\n• O códice agora concede bônus"),
 ("O final do Farol","O último dragão está acordando","Atravesse o Portal Estelar até o Santuário do Sol e da Lua e o Planalto do Dragão Adormecido.","• Capítulos 8 e 9: o fim da história\n• Santuário do Sol e da Lua e Planalto do Dragão Adormecido\n• Duas novas masmorras\n• Nível máximo: 100"),
 ("Maratona de Chefes","Chefe após chefe. Quantos graus você vence?","Lute contra os chefes em sequência, bata seu tempo e ganhe Níveis Estelares após o nível 100.","• Maratona de Chefes: 20 graus contra o relógio\n• Nível Estelar: continue evoluindo após o nível 100\n• Recompensas semanais e novos títulos"),
 ("Deserto do Espelho Partido","A areia virou vidro. Não olhe por muito tempo.","Voe com Ignaros até uma nova terra, gire três prismas e enfrente Zahira, a Rainha dos Espelhos.","• Capítulo 10: o Deserto do Espelho Partido\n• Novo chefe: Zahira, a Rainha dos Espelhos\n• Nova masmorra: a Tumba do Prisma\n• Seis monstros, contratos e tesouros novos"),
 ("Companheiros","11 amiguinhos esperam você na natureza","Encontre companheiros em cada região, dê a comida favorita deles e leve um com você.","• 11 companheiros, um em cada região\n• Alimente-os todo dia para aumentar o Vínculo\n• Cada um tem um talento: buscar itens, farejar tesouros, pescar mais…"),
 ("O Abismo","O fim da história de Nyx","Atravesse a fenda, acenda três lanternas e encontre Nyx sob o Farol Invertido no capítulo final.","• Capítulo 11: O Abismo, o fim da história de Nyx\n• Lute contra a sua própria sombra\n• Nova masmorra: a Cripta da Memória\n• Sete inimigos, contratos e tesouros novos"),
 ("O Pacto do Abismo","Suas regras. Dez chefes estão de volta.","Assine um pacto com Nyx, escolha suas desvantagens e vença as sombras de dez chefes.","• Pacto do Abismo: enfrente dez chefes outra vez\n• Oito desvantagens escolhidas por você\n• Chefe da semana, metas com recompensa e novos títulos")]),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    bad = 0

    def check(lang, what, kind, text):
        nonlocal bad
        if len(text) > LIMIT[kind]:
            bad += 1
            print(f"QUÁ DÀI {lang} {what}: {len(text)}/{LIMIT[kind]} · {text}")
        return text

    for lang, t in T.items():
        lines = [f"# {NAME} · {lang}", "", "Tạo bởi tools/store_text.py, đừng sửa tay.", "", "## Trang cửa hàng (bản 1.0)", "",
            f"**Tên:** {NAME}", "", f"**Phụ đề (App Store):** {check(lang, 'phụ đề', 'subtitle', t['subtitle'])}", "",
            f"**Quảng bá (App Store):** {check(lang, 'quảng bá', 'promo', t['promo'])}", "",
            f"**Từ khóa (App Store):** {check(lang, 'từ khóa', 'keywords', t['keywords'])}", "",
            f"**Mô tả ngắn (Google Play):** {check(lang, 'mô tả ngắn', 'short', t['short'])}", "", "**Mô tả đầy đủ:**", "", "```", "\n\n".join(t["body"]), "```"]
        for version, (name, short, long, new) in zip(VERSIONS, t["v"]):
            lines += ["", f"## Bản {version}", "", "**Có gì mới:**", "", "```", new, "```", "", "**Sự kiện trong ứng dụng (App Store):**", "",
                f"- Tên: {check(lang, version + ' tên', 'event', name)}", f"- Câu ngắn: {check(lang, version + ' ngắn', 'event_short', short)}",
                f"- Câu dài: {check(lang, version + ' dài', 'event_long', long)}"]
        (OUT / f"{lang}.md").write_bytes(("\n".join(lines) + "\n").encode("utf-8"))
    print(f"{len(T)} ngôn ngữ · {bad} chỗ quá dài")
    return bad > 0


if __name__ == "__main__":
    raise SystemExit(main())
