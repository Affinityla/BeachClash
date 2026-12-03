import SpriteKit
import UIKit

// Dimensioni logiche della scena (scalata per adattarsi allo schermo)
let W: CGFloat = 360
let H: CGFloat = 760
let arenaBottom: CGFloat = 120
let riverY: CGFloat = 440
let bridgeXs: [CGFloat] = [80, 280]

let teamColors: [UIColor] = [
    UIColor(red: 0.10, green: 0.62, blue: 0.80, alpha: 1),   // tu
    UIColor(red: 1.00, green: 0.36, blue: 0.31, alpha: 1)    // bot
]

let rarityColors: [UIColor] = [
    UIColor(red: 0.55, green: 0.70, blue: 0.85, alpha: 1),  // Comune
    UIColor(red: 1.00, green: 0.58, blue: 0.18, alpha: 1),  // Rara
    UIColor(red: 0.66, green: 0.36, blue: 0.92, alpha: 1),  // Epica
    UIColor(red: 1.00, green: 0.82, blue: 0.20, alpha: 1)   // Leggendaria
]
let rarityNames = ["Comune", "Rara", "Epica", "Leggendaria"]

func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
    return hypot(a.x - b.x, a.y - b.y)
}

struct CardDef {
    var id: String
    var name: String
    var cost: Int
    var hp: CGFloat = 100
    var dmg: CGFloat = 0
    var rate: CGFloat = 1
    var range: CGFloat = 14
    var speed: CGFloat = 50
    var radius: CGFloat = 10
    var count: Int = 1
    var flying: Bool = false
    var hitsAir: Bool = false
    var buildingsOnly: Bool = false
    var isBuilding: Bool = false
    var isSpell: Bool = false
    var color: UIColor = .white
    var rarity: Int = 0
    var swims: Bool = false
    var life: CGFloat = 30
    var desc: String = ""
    var splash: CGFloat = 0
    var spawnId: String = ""
    var spawnEvery: CGFloat = 0
    var deathDmg: CGFloat = 0
    /// carta esistente di cui riusa abilità, immagine e animazioni (carte arrivate dal server)
    var base: String = ""
    var behavior: String { return base.isEmpty ? id : base }
}

enum Cards {
    /// carte incluse nell'app + carte arrivate dal server
    static private(set) var all: [CardDef] = builtin + RemoteCards.load()
    static func reloadRemote() { all = builtin + RemoteCards.load() }
    static let builtin: [CardDef] = [
        // Comuni
        CardDef(id: "granchi", name: "Granchi", cost: 2, hp: 70, dmg: 28, rate: 0.8, range: 12, speed: 62, radius: 7, count: 3,
                color: UIColor(red: 0.95, green: 0.42, blue: 0.20, alpha: 1), rarity: 0,
                desc: "Tre granchi veloci: ottimi contro i tank."),
        CardDef(id: "pallone", name: "Pallone", cost: 2, hp: 0, dmg: 75, rate: 0, range: 0, speed: 0, radius: 9,
                isSpell: true, color: UIColor(red: 1.0, green: 0.55, blue: 0.15, alpha: 1), rarity: 0,
                desc: "Rimbalza su 3 nemici vicini."),
        CardDef(id: "bagnino", name: "Bagnino", cost: 3, hp: 650, dmg: 70, rate: 1.2, range: 14, speed: 42, radius: 11,
                color: UIColor(red: 0.88, green: 0.12, blue: 0.15, alpha: 1), rarity: 0,
                desc: "Il primo fischio stordisce il nemico."),
        CardDef(id: "scimmia", name: "Scimmia", cost: 3, hp: 260, dmg: 55, rate: 1.1, range: 95, speed: 45, radius: 9,
                hitsAir: true, color: UIColor(red: 0.55, green: 0.35, blue: 0.20, alpha: 1), rarity: 0,
                desc: "Lancia cocchi da lontano, anche in aria."),
        CardDef(id: "gabbiani", name: "Gabbiani", cost: 3, hp: 90, dmg: 32, rate: 1.0, range: 12, speed: 72, radius: 7, count: 3,
                flying: true, hitsAir: true, color: UIColor(white: 0.97, alpha: 1), rarity: 0,
                desc: "Stormo volante che ignora le passerelle."),
        CardDef(id: "fenicottero", name: "Fenicottero", cost: 3, hp: 1100, dmg: 0, rate: 0, range: 0, speed: 0, radius: 15,
                isBuilding: true, color: UIColor(red: 1.0, green: 0.50, blue: 0.70, alpha: 1), rarity: 0, life: 25,
                desc: "Gonfiabile gigante: attira i nemici e li tiene occupati."),
        // Rare
        CardDef(id: "animatore", name: "Animatore", cost: 3, hp: 340, dmg: 40, rate: 1.0, range: 14, speed: 50, radius: 10,
                color: UIColor(red: 0.20, green: 0.75, blue: 0.40, alpha: 1), rarity: 1,
                desc: "Ballo di gruppo: alleati vicini +30% velocità."),
        CardDef(id: "castello", name: "Castello", cost: 4, hp: 900, dmg: 45, rate: 1.0, range: 105, speed: 0, radius: 16,
                hitsAir: true, isBuilding: true, color: UIColor(red: 0.90, green: 0.76, blue: 0.48, alpha: 1), rarity: 1,
                desc: "Difesa che attira i nemici. Dura 30 s."),
        CardDef(id: "surfista", name: "Surfista", cost: 4, hp: 560, dmg: 95, rate: 1.4, range: 14, speed: 78, radius: 10,
                buildingsOnly: true, color: UIColor(red: 0.98, green: 0.80, blue: 0.20, alpha: 1), rarity: 1,
                desc: "Corre dritto agli edifici. Primo colpo doppio."),
        CardDef(id: "nonna", name: "Nonna", cost: 5, hp: 1500, dmg: 85, rate: 1.6, range: 14, speed: 28, radius: 14,
                buildingsOnly: true, color: UIColor(red: 0.58, green: 0.36, blue: 0.75, alpha: 1), rarity: 1,
                desc: "Tank lento che rallenta chi le sta vicino."),
        CardDef(id: "pedalo", name: "Pedalò", cost: 5, hp: 750, dmg: 60, rate: 1.2, range: 14, speed: 44, radius: 15,
                buildingsOnly: true, color: UIColor(white: 0.96, alpha: 1), rarity: 1, swims: true,
                desc: "Attraversa l'acqua ovunque. Rotto, libera 2 Granchi."),
        CardDef(id: "pescatore", name: "Pescatore", cost: 4, hp: 380, dmg: 75, rate: 1.6, range: 115, speed: 38, radius: 10,
                hitsAir: true, color: UIColor(red: 0.45, green: 0.55, blue: 0.30, alpha: 1), rarity: 1,
                desc: "Lancia l'amo da molto lontano, anche contro chi vola."),
        CardDef(id: "moto", name: "Moto d'acqua", cost: 4, hp: 600, dmg: 110, rate: 1.2, range: 14, speed: 95, radius: 12,
                buildingsOnly: true, color: UIColor(red: 0.95, green: 0.25, blue: 0.20, alpha: 1), rarity: 1, swims: true,
                desc: "Velocissima: sfreccia anche sull'acqua verso gli edifici."),
        // Epiche
        CardDef(id: "onda", name: "Onda", cost: 3, hp: 0, dmg: 150, rate: 0, range: 0, speed: 0, radius: 12,
                isSpell: true, color: UIColor(red: 0.20, green: 0.60, blue: 0.95, alpha: 1), rarity: 2,
                desc: "Danneggia e respinge i nemici nell'area."),
        CardDef(id: "medusa", name: "Medusa", cost: 3, hp: 200, dmg: 190, rate: 0, range: 22, speed: 0, radius: 11,
                isBuilding: true, color: UIColor(red: 1.0, green: 0.55, blue: 0.85, alpha: 1), rarity: 2, life: 40,
                desc: "Trappola nascosta: esplode quando la calpestano."),
        CardDef(id: "carretto", name: "Gelati", cost: 4, hp: 500, dmg: 0, rate: 0, range: 0, speed: 0, radius: 15,
                isBuilding: true, color: UIColor(red: 1.0, green: 0.92, blue: 0.95, alpha: 1), rarity: 2, life: 40,
                desc: "Carretto: +1 ghiacciolo ogni 8 secondi."),
        CardDef(id: "squalo", name: "Squalo", cost: 5, hp: 950, dmg: 150, rate: 1.5, range: 14, speed: 55, radius: 14,
                color: UIColor(red: 0.45, green: 0.55, blue: 0.65, alpha: 1), rarity: 2, swims: true,
                desc: "Nuota ovunque e morde fortissimo."),
        CardDef(id: "crema", name: "Crema solare", cost: 3, hp: 0, dmg: 260, rate: 0, range: 0, speed: 0, radius: 11,
                isSpell: true, color: UIColor(red: 1.0, green: 0.85, blue: 0.25, alpha: 1), rarity: 2,
                desc: "Cura le tue truppe e i tuoi ombrelloni nell'area."),
        CardDef(id: "tromba", name: "Tromba d'aria", cost: 4, hp: 0, dmg: 45, rate: 0, range: 0, speed: 0, radius: 12,
                isSpell: true, color: UIColor(red: 0.60, green: 0.70, blue: 0.80, alpha: 1), rarity: 2,
                desc: "Risucchia i nemici al centro per 3 secondi e li danneggia."),
        // Leggendarie
        CardDef(id: "temporale", name: "Temporale", cost: 6, hp: 0, dmg: 230, rate: 0, range: 0, speed: 0, radius: 12,
                isSpell: true, color: UIColor(red: 0.35, green: 0.38, blue: 0.50, alpha: 1), rarity: 3,
                desc: "Fulmini ad area e sabbia bagnata che rallenta 5 s."),
        CardDef(id: "re", name: "Re del Lido", cost: 7, hp: 2600, dmg: 120, rate: 1.5, range: 16, speed: 32, radius: 17,
                buildingsOnly: true, color: UIColor(red: 0.95, green: 0.55, blue: 0.30, alpha: 1), rarity: 3,
                desc: "Boss che chiama un Bagnino ogni 7 secondi."),
        CardDef(id: "polpo", name: "Polpo", cost: 6, hp: 1300, dmg: 75, rate: 1.1, range: 16, speed: 40, radius: 15,
                color: UIColor(red: 0.80, green: 0.30, blue: 0.45, alpha: 1), rarity: 3, swims: true,
                desc: "Otto tentacoli: colpisce tutti i nemici attorno a sé."),
        // --- Espansione: 20 carte nuove ---
        CardDef(id: "paguro", name: "Paguro", cost: 1, hp: 230, dmg: 40, rate: 1.1, range: 12, speed: 45, radius: 8,
                color: UIColor(red: 0.95, green: 0.60, blue: 0.35, alpha: 1), rarity: 0,
                desc: "Costa solo 1: piccolo ma corazzato dalla conchiglia."),
        CardDef(id: "pistola", name: "Pistola d'acqua", cost: 2, hp: 190, dmg: 34, rate: 0.8, range: 80, speed: 50, radius: 9,
                hitsAir: true, color: UIColor(red: 0.20, green: 0.70, blue: 0.95, alpha: 1), rarity: 0,
                desc: "Spruzzi rapidi da distanza, anche in aria."),
        CardDef(id: "zanzare", name: "Zanzare", cost: 3, hp: 42, dmg: 18, rate: 0.7, range: 10, speed: 88, radius: 5, count: 5,
                flying: true, hitsAir: true, color: UIColor(red: 0.30, green: 0.28, blue: 0.32, alpha: 1), rarity: 0,
                desc: "Sciame di 5 zanzare velocissime e fastidiose."),
        CardDef(id: "secchiata", name: "Secchiata", cost: 2, hp: 0, dmg: 120, rate: 0, range: 0, speed: 0, radius: 10,
                isSpell: true, color: UIColor(red: 0.25, green: 0.55, blue: 0.95, alpha: 1), rarity: 0,
                desc: "Un secchio d'acqua gelata: danno e stordimento breve."),
        CardDef(id: "racchettoni", name: "Racchettoni", cost: 3, hp: 300, dmg: 48, rate: 1.0, range: 14, speed: 55, radius: 9, count: 2,
                color: UIColor(red: 0.95, green: 0.45, blue: 0.20, alpha: 1), rarity: 0,
                desc: "Due giocatori di racchettoni che lavorano in coppia."),
        CardDef(id: "vongole", name: "Vongole", cost: 2, hp: 38, dmg: 16, rate: 0.9, range: 10, speed: 52, radius: 5, count: 6,
                color: UIColor(red: 0.88, green: 0.82, blue: 0.72, alpha: 1), rarity: 0,
                desc: "Sei vongole che mordono tutto quello che incontrano."),
        CardDef(id: "pallavolista", name: "Pallavolista", cost: 4, hp: 420, dmg: 60, rate: 1.3, range: 90, speed: 45, radius: 10,
                hitsAir: true, color: UIColor(red: 0.20, green: 0.45, blue: 0.85, alpha: 1), rarity: 1,
                desc: "Schiacciate ad area: colpisce anche chi sta vicino.", splash: 30),
        CardDef(id: "cabina", name: "Cabina", cost: 5, hp: 850, dmg: 0, rate: 0, range: 0, speed: 0, radius: 15,
                isBuilding: true, color: UIColor(red: 0.30, green: 0.60, blue: 0.95, alpha: 1), rarity: 1, life: 40,
                desc: "Cabina del lido: fa uscire un Bagnino ogni 9 secondi.", spawnId: "bagnino", spawnEvery: 9),
        CardDef(id: "aquilone", name: "Aquilone", cost: 4, hp: 360, dmg: 55, rate: 1.2, range: 70, speed: 50, radius: 10,
                flying: true, hitsAir: true, color: UIColor(red: 0.95, green: 0.30, blue: 0.45, alpha: 1), rarity: 1,
                desc: "Vola e attacca da lontano trascinato dal vento."),
        CardDef(id: "bodybuilder", name: "Bodybuilder", cost: 5, hp: 1400, dmg: 140, rate: 1.5, range: 14, speed: 36, radius: 13,
                color: UIColor(red: 0.85, green: 0.55, blue: 0.35, alpha: 1), rarity: 1,
                desc: "Muscoli da spiaggia: tanta vita e pugni pesanti."),
        CardDef(id: "cuoco", name: "Grigliatore", cost: 4, hp: 700, dmg: 80, rate: 1.2, range: 16, speed: 42, radius: 11,
                color: UIColor(red: 0.95, green: 0.95, blue: 0.95, alpha: 1), rarity: 1,
                desc: "Colpi di paletta ad area sulle truppe vicine.", splash: 26),
        CardDef(id: "sub", name: "Sub", cost: 4, hp: 420, dmg: 85, rate: 1.4, range: 72, speed: 46, radius: 10,
                color: UIColor(red: 0.15, green: 0.20, blue: 0.28, alpha: 1), rarity: 1, swims: true,
                desc: "Nuota ovunque e colpisce con il fucile da sub."),
        CardDef(id: "barbecue", name: "Barbecue", cost: 4, hp: 600, dmg: 55, rate: 1.0, range: 42, speed: 0, radius: 14,
                isBuilding: true, color: UIColor(red: 0.25, green: 0.25, blue: 0.28, alpha: 1), rarity: 2,
                desc: "Brucia tutti i nemici di terra vicini. Dura 30 s.", splash: 40),
        CardDef(id: "granita", name: "Granita", cost: 4, hp: 0, dmg: 45, rate: 0, range: 0, speed: 0, radius: 11,
                isSpell: true, color: UIColor(red: 0.45, green: 0.80, blue: 1.0, alpha: 1), rarity: 2,
                desc: "Congela tutto nell'area per 2,5 secondi."),
        CardDef(id: "fuochi", name: "Fuochi d'artificio", cost: 5, hp: 0, dmg: 420, rate: 0, range: 0, speed: 0, radius: 11,
                isSpell: true, color: UIColor(red: 1.0, green: 0.35, blue: 0.35, alpha: 1), rarity: 2,
                desc: "Il razzo di Ferragosto: danno enorme in un'area piccola."),
        CardDef(id: "delfino", name: "Delfino", cost: 5, hp: 720, dmg: 160, rate: 1.3, range: 14, speed: 82, radius: 13,
                buildingsOnly: true, color: UIColor(red: 0.45, green: 0.65, blue: 0.85, alpha: 1), rarity: 2, swims: true,
                desc: "Salta tra le onde dritto verso gli edifici."),
        CardDef(id: "retata", name: "Retata", cost: 3, hp: 0, dmg: 0, rate: 0, range: 0, speed: 0, radius: 11,
                isSpell: true, color: UIColor(red: 0.55, green: 0.45, blue: 0.30, alpha: 1), rarity: 2,
                desc: "Lancia 3 Granchi ovunque, anche nella metà nemica.", spawnId: "granchi"),
        CardDef(id: "sirena", name: "Sirena", cost: 5, hp: 520, dmg: 55, rate: 1.1, range: 100, speed: 42, radius: 11,
                hitsAir: true, color: UIColor(red: 0.20, green: 0.75, blue: 0.70, alpha: 1), rarity: 3, swims: true,
                desc: "Canta da lontano e ogni 3 s cura gli alleati vicini."),
        CardDef(id: "balena", name: "Balena", cost: 8, hp: 3300, dmg: 150, rate: 1.8, range: 16, speed: 22, radius: 19,
                buildingsOnly: true, color: UIColor(red: 0.30, green: 0.45, blue: 0.70, alpha: 1), rarity: 3, swims: true,
                desc: "Gigantesca. Quando cade, l'onda colpisce tutti attorno.", deathDmg: 320),
        CardDef(id: "dj", name: "DJ del Lido", cost: 5, hp: 900, dmg: 0, rate: 0, range: 0, speed: 0, radius: 15,
                isBuilding: true, color: UIColor(red: 0.55, green: 0.25, blue: 0.85, alpha: 1), rarity: 3, life: 35,
                desc: "La musica carica gli alleati: più veloci e colpi più rapidi."),
        // --- Espansione 2 ---
        CardDef(id: "anguria", name: "Anguria", cost: 2, hp: 0, dmg: 95, rate: 0, range: 0, speed: 0, radius: 11,
                isSpell: true, color: UIColor(red: 0.30, green: 0.70, blue: 0.30, alpha: 1), rarity: 0,
                desc: "Rotola e spinge indietro le truppe piccole."),
        CardDef(id: "bagnanti", name: "Bagnanti", cost: 3, hp: 120, dmg: 30, rate: 0.9, range: 12, speed: 55, radius: 7, count: 4,
                color: UIColor(red: 0.95, green: 0.55, blue: 0.60, alpha: 1), rarity: 0, swims: true,
                desc: "Quattro nuotatori che attraversano l'acqua ovunque."),
        CardDef(id: "tartaruga", name: "Tartaruga", cost: 3, hp: 950, dmg: 35, rate: 1.4, range: 12, speed: 22, radius: 12,
                color: UIColor(red: 0.35, green: 0.62, blue: 0.35, alpha: 1), rarity: 0, swims: true,
                desc: "Lenta ma corazzata: un muro che nuota."),
        CardDef(id: "riccio", name: "Riccio di mare", cost: 2, hp: 150, dmg: 130, rate: 0, range: 18, speed: 0, radius: 9,
                isBuilding: true, color: UIColor(red: 0.30, green: 0.20, blue: 0.35, alpha: 1), rarity: 0, life: 35,
                desc: "Trappola nascosta: punge chi lo calpesta."),
        CardDef(id: "pellicano", name: "Pellicano", cost: 4, hp: 700, dmg: 70, rate: 1.3, range: 14, speed: 48, radius: 12,
                flying: true, hitsAir: true, color: UIColor(white: 0.96, alpha: 1), rarity: 1,
                desc: "Grande uccello resistente che colpisce in volo."),
        CardDef(id: "fotografo", name: "Fotografo", cost: 4, hp: 380, dmg: 45, rate: 1.5, range: 88, speed: 44, radius: 10,
                hitsAir: true, color: UIColor(red: 0.25, green: 0.25, blue: 0.30, alpha: 1), rarity: 1,
                desc: "Il flash acceca: ogni scatto stordisce il bersaglio."),
        CardDef(id: "granchione", name: "Granchio gigante", cost: 6, hp: 1800, dmg: 110, rate: 1.4, range: 16, speed: 34, radius: 15,
                color: UIColor(red: 0.90, green: 0.30, blue: 0.20, alpha: 1), rarity: 2,
                desc: "Chele enormi che colpiscono tutto attorno.", splash: 24),
        CardDef(id: "cocktail", name: "Cocktail", cost: 3, hp: 0, dmg: 0, rate: 0, range: 0, speed: 0, radius: 11,
                isSpell: true, color: UIColor(red: 1.0, green: 0.50, blue: 0.40, alpha: 1), rarity: 2,
                desc: "Le tue truppe nell'area diventano più veloci per 6 s."),
        CardDef(id: "faro", name: "Faro", cost: 6, hp: 1400, dmg: 80, rate: 1.2, range: 160, speed: 0, radius: 16,
                hitsAir: true, isBuilding: true, color: UIColor(red: 0.95, green: 0.95, blue: 0.95, alpha: 1), rarity: 3, life: 40,
                desc: "Difesa dalla gittata enorme, illumina tutta la spiaggia."),
        CardDef(id: "maremoto", name: "Maremoto", cost: 7, hp: 0, dmg: 230, rate: 0, range: 0, speed: 0, radius: 12,
                isSpell: true, color: UIColor(red: 0.10, green: 0.45, blue: 0.85, alpha: 1), rarity: 3,
                desc: "Un'onda larga quanto la spiaggia travolge tutto."),
        // --- Espansione 3 ---
        CardDef(id: "stelle", name: "Stelle marine", cost: 2, hp: 85, dmg: 22, rate: 0.9, range: 10, speed: 40, radius: 6, count: 4,
                color: UIColor(red: 1.0, green: 0.55, blue: 0.35, alpha: 1), rarity: 0,
                desc: "Quattro stelle marine testarde che non mollano mai."),
        CardDef(id: "foca", name: "Foca", cost: 3, hp: 520, dmg: 55, rate: 1.1, range: 14, speed: 50, radius: 12,
                color: UIColor(red: 0.6, green: 0.62, blue: 0.66, alpha: 1), rarity: 0, swims: true,
                desc: "Scivola in acqua e in spiaggia con la stessa grazia."),
        CardDef(id: "ciclista", name: "Ciclista", cost: 3, hp: 380, dmg: 62, rate: 1.0, range: 14, speed: 86, radius: 10,
                color: UIColor(red: 0.25, green: 0.65, blue: 0.95, alpha: 1), rarity: 0,
                desc: "Pedala velocissimo sul lungomare e colpisce di sorpresa."),
        CardDef(id: "bagnina", name: "Bagnina", cost: 4, hp: 420, dmg: 50, rate: 1.2, range: 90, speed: 46, radius: 10,
                hitsAir: true, color: UIColor(red: 0.9, green: 0.16, blue: 0.2, alpha: 1), rarity: 1,
                desc: "Lancia il salvagente: chi viene colpito rallenta."),
        CardDef(id: "gelataio", name: "Gelataio", cost: 3, hp: 320, dmg: 44, rate: 1.0, range: 85, speed: 46, radius: 10,
                hitsAir: true, color: UIColor(red: 1.0, green: 0.6, blue: 0.75, alpha: 1), rarity: 1,
                desc: "Tira palline di gelato che congelano per un attimo."),
        CardDef(id: "cavalluccio", name: "Cavalluccio", cost: 3, hp: 290, dmg: 46, rate: 1.0, range: 80, speed: 44, radius: 10,
                hitsAir: true, color: UIColor(red: 1.0, green: 0.68, blue: 0.25, alpha: 1), rarity: 1, swims: true,
                desc: "Sputa bolle da lontano e nuota ovunque."),
        CardDef(id: "aragosta", name: "Aragosta", cost: 5, hp: 1400, dmg: 95, rate: 1.4, range: 16, speed: 36, radius: 14,
                color: UIColor(red: 0.86, green: 0.25, blue: 0.18, alpha: 1), rarity: 2,
                desc: "Corazzata: le chele colpiscono chi le sta vicino.", splash: 20),
        CardDef(id: "pirata", name: "Pirata", cost: 5, hp: 1050, dmg: 120, rate: 1.3, range: 16, speed: 44, radius: 13,
                color: UIColor(red: 0.67, green: 0.16, blue: 0.16, alpha: 1), rarity: 2,
                desc: "All'arrembaggio! La sciabola colpisce in un'area.", splash: 22),
        CardDef(id: "capitano", name: "Capitano", cost: 6, hp: 1150, dmg: 110, rate: 1.6, range: 100, speed: 34, radius: 14,
                hitsAir: true, color: UIColor(red: 0.12, green: 0.16, blue: 0.32, alpha: 1), rarity: 3, swims: true,
                desc: "Comanda il porto: colpi di cannone ad area da lontano.", splash: 30),
        CardDef(id: "orca", name: "Orca", cost: 7, hp: 2200, dmg: 220, rate: 1.6, range: 16, speed: 50, radius: 18,
                buildingsOnly: true, color: UIColor(red: 0.12, green: 0.13, blue: 0.16, alpha: 1), rarity: 3, swims: true,
                desc: "La regina del mare: punta dritta alle torri e morde fortissimo.")
    ]

    static let defaultDeck = ["granchi", "bagnino", "scimmia", "gabbiani", "surfista", "nonna", "castello", "onda"]

    static func byId(_ id: String) -> CardDef? {
        return all.first { $0.id == id }
    }
}

final class Entity {
    let team: Int
    var pos: CGPoint
    var hp: CGFloat
    let maxHp: CGFloat
    let radius: CGFloat
    let isTower: Bool
    let isKing: Bool
    let def: CardDef?
    let dmg: CGFloat
    let rate: CGFloat
    let range: CGFloat
    var atkTimer: CGFloat = 0.3
    var active: Bool
    var stun: CGFloat = 0
    var slow: CGFloat = 0
    var buff: CGFloat = 0
    var tick: CGFloat = 0
    var leftSideClip: LidoClip?
    var frontClip: LidoClip?
    var backClip: LidoClip?
    var sideClip: LidoClip?
    var travelSpeed: CGFloat = 0
    var travelHeading: CGFloat?
    var strikeTime: CGFloat = -1
    var windup: CGFloat = 0
    var turnLoad: CGFloat = 0
    var tailBend: CGFloat = 0
    var tailGridIndex = 8
    var recoilTime: CGFloat = 0
    var recoilVector = CGPoint.zero
    let gesture: AttackGesture
    var alternateHand = false
    var usedGestureGrid = false
    var contactFrame = false
    var lungeDuration: CGFloat = 0.26
    var restBarY: CGFloat = 0
    var turnBlend: CGFloat = 1
    var strideScale: CGFloat = 1
    var figureHeight: CGFloat = 0
    var gait: LidoGait?
    var posePosition = CGPoint.zero
    var strideWeight: CGFloat = 0
    var travelLean: CGFloat = 0
    var breathPhase = CGFloat.random(in: 0...(2 * .pi))
    var walk = CGFloat.random(in: 0...(2 * .pi))
    var moving = false
    var facing: CGFloat = 1
    var walkFrames: [SKTexture] = []
    var dirFrames: [String: [SKTexture]] = [:]   // viste: front, back, side, atk
    var dir = "front"
    var animDir = ""
    var baseTexture: SKTexture?
    var firstHit = true
    var lungeT: CGFloat = 0
    var pushV = CGPoint.zero
    var pushT: CGFloat = 0
    var crackLevel = 0
    var lastStep = CGPoint.zero
    var stepSide: CGFloat = 1
    var shadowBaseY: CGFloat = 0
    var castShadow: SKSpriteNode?
    var lungeDir = CGPoint.zero
    var abilityUsed = false
    var frenzy: CGFloat = 0
    let node = SKNode()
    var art: SKNode?
    let barBg: SKSpriteNode
    let hpFill: SKSpriteNode
    let barWidth: CGFloat

    init(team: Int, pos: CGPoint, hp: CGFloat, radius: CGFloat, isTower: Bool, isKing: Bool,
         def: CardDef?, dmg: CGFloat, rate: CGFloat, range: CGFloat) {
        self.team = team
        self.pos = pos
        self.hp = hp
        self.maxHp = hp
        self.radius = radius
        self.isTower = isTower
        self.isKing = isKing
        self.def = def
        self.gesture = AttackGesture(card: def)
        self.dmg = dmg
        self.rate = rate
        self.range = range
        self.active = !isKing
        let bw = max(18, radius * 2 + 4)
        self.barWidth = bw
        self.barBg = SKSpriteNode(color: UIColor(white: 0, alpha: 0.5), size: CGSize(width: bw + 2, height: 6))
        self.hpFill = SKSpriteNode(color: teamColors[team], size: CGSize(width: bw, height: 4))
    }

    var visualMass: CGFloat {
        min(1, max(0, (radius - 6) / 14 * 0.55 + maxHp / 3200 * 0.45))
    }
    var contactDelay: CGFloat {
        min(max(0.08, rate * 0.65), (leftSideClip == nil ? gesture.stroke.delay : 0.39) * (0.90 + 0.22 * visualMass))
    }
    var recoveryDuration: CGFloat {
        min(max(0.12, rate * 0.62), (leftSideClip == nil ? gesture.stroke.settle : 0.48) * (0.92 + 0.18 * visualMass))
    }
    var dead: Bool { return hp <= 0 }
    var flying: Bool { return def?.flying ?? false }
    var swims: Bool { return def?.swims ?? false }
    var ignoresWater: Bool { return flying || swims }
    var isStructure: Bool { return isTower || (def?.isBuilding ?? false) }
    var canHitAir: Bool { return def?.hitsAir ?? true }
    var buildingsOnly: Bool { return def?.buildingsOnly ?? false }
    var sourceId: String { return def?.id ?? "torre" }
    var id: String { return def?.id ?? "" }
    var beh: String { return def?.behavior ?? "" }
}

final class Projectile {
    let node: SKNode
    var pos: CGPoint
    weak var target: Entity?
    let dmg: CGFloat
    let source: String
    let team: Int
    var splash: CGFloat = 0
    var hitsAir = false
    var trail: CGFloat = 0
    var stunOnHit: CGFloat = 0
    var slowOnHit: CGFloat = 0
    var kind = "drop"
    var total: CGFloat = 1
    var arc: CGFloat = 0
    var spin: CGFloat = 0
    var speed: CGFloat = 320
    var faceDir = false
    var wobble = false
    var shadow: SKNode?
    var fishingLine: SKShapeNode?
    weak var angler: Entity?
    var rodOffset = CGPoint.zero
    var aim: CGPoint

    init(from: CGPoint, target: Entity, dmg: CGFloat, source: String, team: Int, node: SKNode) {
        self.pos = from
        self.aim = target.pos
        self.total = max(1, hypot(target.pos.x - from.x, target.pos.y - from.y))
        self.target = target
        self.dmg = dmg
        self.source = source
        self.team = team
        self.node = node
        node.position = from
        node.zPosition = 60
    }
}


// MARK: - Bilanciatore IA
// Due livelli:
// 1) Taratura di base: correzioni fisse decise analizzando vita, danni, velocità, gittata e abilità di tutte le carte
//    rispetto al loro costo (le carte fuori scala sono state riportate nella media).
// 2) Bilanciatore in partita: osserva chi vince e cosa fa ogni carta (danni fatti e danni assorbiti per ghiacciolo)
//    e ritocca separatamente VITA o DANNI, a piccoli passi, solo quando ha abbastanza partite per esserne sicuro.
enum Balance {
    static let minMult: CGFloat = 0.70
    static let maxMult: CGFloat = 1.35
    static let minMatches: Double = 5

    /// Taratura di base: fattore su vita e danni (1 = invariato)
    static let base: [String: CGFloat] = [
        // troppo deboli per quello che costano
        "pescatore": 1.20, "fotografo": 1.15, "aquilone": 1.20, "guardiano_faro": 1.18, "costruttore_sabbia": 1.20,
        "tartaruga": 1.20, "pedalo": 1.15, "cavalluccio": 1.15, "scimmia": 1.12, "giocoliere": 1.14, "sub": 1.12, "kitesurf": 1.10,
        // troppo forti per quello che costano
        "granchione": 0.94, "barca_capitano": 0.92, "stelle": 0.91, "orca": 0.91, "bagnanti": 0.90, "pirata": 0.90,
        "racchettoni": 0.88, "orca_ariete": 0.86, "piratessa": 0.82, "banana_boat": 0.80, "paguro": 0.85,
        // incantesimi e edifici
        "sabbie_mobili": 0.82, "secchiata": 0.92
    ]
    /// Durata extra per gli edifici che producevano troppo poco
    static let lifeBoost: [String: CGFloat] = ["chiosco_gelati": 1.22]

    static var hpMults: [String: Double] {
        get { return UserDefaults.standard.dictionary(forKey: "bal_hp") as? [String: Double] ?? migrated }
        set { UserDefaults.standard.set(newValue, forKey: "bal_hp") }
    }
    static var dmgMults: [String: Double] {
        get { return UserDefaults.standard.dictionary(forKey: "bal_dmg") as? [String: Double] ?? migrated }
        set { UserDefaults.standard.set(newValue, forKey: "bal_dmg") }
    }
    /// i vecchi moltiplicatori unici diventano il punto di partenza per vita e danni
    private static var migrated: [String: Double] { return UserDefaults.standard.dictionary(forKey: "bal_mult") as? [String: Double] ?? [:] }

    /// compatibilità: media dei due ritocchi
    static var multipliers: [String: Double] {
        get {
            var out: [String: Double] = [:]
            for id in Set(hpMults.keys).union(dmgMults.keys) { out[id] = ((hpMults[id] ?? 1) + (dmgMults[id] ?? 1)) / 2 }
            return out
        }
        set { hpMults = newValue; dmgMults = newValue }
    }
    /// [partite pesate, vittorie pesate, danni fatti, danni assorbiti, carte giocate]
    static var stats: [String: [Double]] {
        get { return UserDefaults.standard.dictionary(forKey: "bal_stats2") as? [String: [Double]] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: "bal_stats2") }
    }
    static var log: [String] {
        get { return UserDefaults.standard.stringArray(forKey: "bal_log") ?? [] }
        set { UserDefaults.standard.set(Array(newValue.suffix(30)), forKey: "bal_log") }
    }

    static func hpMult(_ id: String) -> CGFloat { return (base[id] ?? 1) * CGFloat(hpMults[id] ?? 1) }
    static func dmgMult(_ id: String) -> CGFloat { return (base[id] ?? 1) * CGFloat(dmgMults[id] ?? 1) }
    /// ritocco complessivo (per i pannelli)
    static func mult(_ id: String) -> CGFloat { return (hpMult(id) + dmgMult(id)) / 2 }
    /// solo la parte decisa dall'IA in partita (senza la taratura di base)
    static func aiHp(_ id: String) -> Double { return hpMults[id] ?? 1 }
    static func aiDmg(_ id: String) -> Double { return dmgMults[id] ?? 1 }

    /// Carta con i valori corretti
    static func adjusted(_ c: CardDef) -> CardDef {
        let h = hpMult(c.id), d = dmgMult(c.id)
        var a = c
        if h != 1 { a.hp *= h }
        if d != 1 { a.dmg *= d; a.deathDmg *= d }
        if let l = lifeBoost[c.id] { a.life *= l }
        return a
    }

    /// Registra una partita. Ogni carta conta UNA volta per partita (non una per ogni volta che la giochi),
    /// e le partite con molta differenza di livello contano meno.
    static func record(plays: [[String: Int]], dealt: [[String: CGFloat]], taken: [[String: CGFloat]], winner: Int?, levelGap: [Int: CGFloat]) -> [String] {
        var st = stats
        for team in 0..<2 {
            let w = Double(1 / (1 + 0.5 * abs(levelGap[team] ?? 0)))
            for (id, n) in plays[team] {
                var v = st[id] ?? [0, 0, 0, 0, 0]
                while v.count < 5 { v.append(0) }
                v[0] += w
                if winner == team { v[1] += w } else if winner == nil { v[1] += w * 0.5 }
                v[2] += Double(dealt[team][id] ?? 0)
                v[3] += Double(taken[team][id] ?? 0)
                v[4] += Double(n)
                st[id] = v
            }
        }
        stats = st
        return evaluate()
    }

    static func evaluate() -> [String] {
        var st = stats
        var hm = hpMults, dm = dmgMults
        var changes: [String] = []
        let ready = st.filter { $0.value.count >= 5 && $0.value[0] >= minMatches }
        guard ready.count >= 4 else { return [] }
        // medie per ghiacciolo speso (danni fatti e danni assorbiti) tra le carte che fanno quella cosa
        func per(_ v: [Double], _ k: Int, _ c: CardDef) -> Double { return v[k] / max(1, v[4] * Double(c.cost)) }
        var dpe: [Double] = [], tpe: [Double] = []
        for (id, v) in ready {
            guard let c = Cards.byId(id), !c.isSpell else { continue }
            if c.dmg > 0 { dpe.append(per(v, 2, c)) }
            if c.hp > 0 { tpe.append(per(v, 3, c)) }
        }
        func median(_ a: [Double]) -> Double { let s = a.sorted(); return s.isEmpty ? 0 : s[s.count / 2] }
        let mDpe = median(dpe), mTpe = median(tpe)
        for (id, v) in ready {
            guard let c = Cards.byId(id), c.dmg > 0 || c.hp > 0 else { continue }
            // percentuale di vittorie "prudente": parte da 50% e si sposta solo con tante partite
            let wr = (v[1] + 4) / (v[0] + 8)
            let dev = wr - 0.5
            let dRatio = (c.dmg > 0 && mDpe > 0 && !c.isSpell) ? per(v, 2, c) / mDpe : 1
            let tRatio = (c.hp > 0 && mTpe > 0 && !c.isSpell) ? per(v, 3, c) / mTpe : 1
            let step = min(0.08, 0.03 + abs(dev) * 0.25)
            var note: String? = nil
            let pct = Int(round(wr * 100))
            if dev > 0.1 {
                // troppo forte: tolgo dalla parte che rende di più
                if dRatio >= tRatio || c.hp <= 0 {
                    dm[id] = max(Double(minMult), (dm[id] ?? 1) * (1 - step)); note = "\(c.name): vince il \(pct)% delle partite → −\(Int(step * 100))% danni"
                } else {
                    hm[id] = max(Double(minMult), (hm[id] ?? 1) * (1 - step)); note = "\(c.name): vince il \(pct)% delle partite e incassa troppo → −\(Int(step * 100))% vita"
                }
            } else if dev < -0.1 {
                // troppo debole: aiuto la parte che rende di meno
                if (dRatio <= tRatio && c.dmg > 0) || c.hp <= 0 {
                    dm[id] = min(Double(maxMult), (dm[id] ?? 1) * (1 + step)); note = "\(c.name): vince solo il \(pct)% → +\(Int(step * 100))% danni"
                } else {
                    hm[id] = min(Double(maxMult), (hm[id] ?? 1) * (1 + step)); note = "\(c.name): vince solo il \(pct)% e muore subito → +\(Int(step * 100))% vita"
                }
            } else if c.dmg > 0 && !c.isSpell && dRatio > 1.7 {
                dm[id] = max(Double(minMult), (dm[id] ?? 1) * 0.96); note = "\(c.name): fa troppi danni per quello che costa → −4% danni"
            } else if c.dmg > 0 && !c.isSpell && dRatio < 0.45 && v[4] >= 8 {
                dm[id] = min(Double(maxMult), (dm[id] ?? 1) * 1.04); note = "\(c.name): fa pochissimi danni per quello che costa → +4% danni"
            }
            guard let n = note else { continue }
            changes.append(n)
            // non azzero tutto: tengo metà della storia, così non oscilla avanti e indietro
            st[id] = v.map { $0 * 0.5 }
        }
        hpMults = hm
        dmgMults = dm
        stats = st
        if !changes.isEmpty { log = log + changes }
        return changes
    }

    /// Torna ai valori della taratura di base (cancella i ritocchi dell'IA)
    static func reset() {
        hpMults = [:]; dmgMults = [:]; stats = [:]
        UserDefaults.standard.removeObject(forKey: "bal_mult")
        log = log + ["Ritocchi azzerati: si riparte dalla taratura di base"]
    }

    /// Elenco leggibile delle carte ritoccate (per le regole)
    static func summary(limit: Int) -> [String] {
        var rows: [(String, Double)] = []
        for c in Cards.all {
            let h = Double(hpMult(c.id)), d = Double(dmgMult(c.id))
            if abs(h - 1) < 0.005 && abs(d - 1) < 0.005 { continue }
            func f(_ x: Double) -> String { let p = Int(round((x - 1) * 100)); return p == 0 ? "=" : (p > 0 ? "+\(p)%" : "\(p)%") }
            rows.append(("\(c.name): vita \(f(h)), danni \(f(d))", abs(h - 1) + abs(d - 1)))
        }
        return rows.sorted { $0.1 > $1.1 }.prefix(limit).map { $0.0 }
    }
}

extension Cards {
    static func live(_ id: String) -> CardDef? {
        guard let c = byId(id) else { return nil }
        return Balance.adjusted(c)
    }
}

/// Carte scaricate dal server AFFINITY (salvate per l'uso offline)
enum RemoteCards {
    static func load() -> [CardDef] {
        guard let data = UserDefaults.standard.data(forKey: "remote_cards"),
              let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return parse(arr)
    }
    static func save(_ arr: [[String: Any]]) {
        if let d = try? JSONSerialization.data(withJSONObject: arr) { UserDefaults.standard.set(d, forKey: "remote_cards") }
        Cards.reloadRemote()
    }
    static func parse(_ arr: [[String: Any]]) -> [CardDef] {
        let builtinIds = Set(Cards.builtin.map { $0.id })
        var out: [CardDef] = []
        func f(_ d: [String: Any], _ k: String, _ def: CGFloat) -> CGFloat { return CGFloat((d[k] as? NSNumber)?.doubleValue ?? Double(def)) }
        func b(_ d: [String: Any], _ k: String) -> Bool { return (d[k] as? Bool) ?? false }
        for d in arr {
            guard let id = d["id"] as? String, let name = d["name"] as? String, !builtinIds.contains(id),
                  id.allSatisfy({ $0.isLowercase || $0.isNumber || $0 == "_" }), !out.contains(where: { $0.id == id }) else { continue }
            let base = d["base"] as? String ?? ""
            guard base.isEmpty || builtinIds.contains(base) else { continue }
            let cost = min(9, max(1, (d["cost"] as? Int) ?? 3))
            var c = CardDef(id: id, name: name, cost: cost)
            c.hp = min(5000, max(0, f(d, "hp", 300))); c.dmg = min(600, max(0, f(d, "dmg", 50)))
            c.rate = f(d, "rate", 1); c.range = min(200, f(d, "range", 14)); c.speed = min(130, f(d, "speed", 50))
            c.radius = min(20, max(4, f(d, "radius", 10))); c.count = min(8, max(1, (d["count"] as? Int) ?? 1))
            c.flying = b(d, "flying"); c.hitsAir = b(d, "hitsAir"); c.buildingsOnly = b(d, "buildingsOnly")
            c.isBuilding = b(d, "isBuilding"); c.isSpell = b(d, "isSpell"); c.swims = b(d, "swims")
            c.rarity = min(3, max(0, (d["rarity"] as? Int) ?? 0)); c.life = f(d, "life", 30)
            c.desc = d["desc"] as? String ?? ""; c.splash = f(d, "splash", 0); c.deathDmg = f(d, "deathDmg", 0)
            c.spawnId = d["spawnId"] as? String ?? ""; c.spawnEvery = f(d, "spawnEvery", 0)
            c.base = base
            if let col = d["color"] as? [NSNumber], col.count == 3 {
                c.color = UIColor(red: CGFloat(col[0].doubleValue), green: CGFloat(col[1].doubleValue), blue: CGFloat(col[2].doubleValue), alpha: 1)
            } else if let bc = Cards.builtin.first(where: { $0.id == base }) { c.color = bc.color }
            out.append(c)
        }
        return out
    }
}
