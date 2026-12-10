/// Every element of the surface specs as a constant, so that a typo in an
/// identifier is a compile error (R-00-11, `03-ENGINEERING/ARCHITECTURE.md` §6).
/// The value of each is `sNN.<element>`, exactly as the element table writes it.
public enum FSID {
    /// The elements of S01.
    public enum S01 {
        public static let wordmark = FSAccessibilityID("s01.wordmark")
        public static let tagline = FSAccessibilityID("s01.tagline")
        public static let promise = FSAccessibilityID("s01.promise")
        public static let art = FSAccessibilityID("s01.art")
        public static let getStarted = FSAccessibilityID("s01.get-started")
    }
    /// The elements of S02.
    public enum S02 {
        public static let title = FSAccessibilityID("s02.title")
        public static let saved = FSAccessibilityID("s02.saved")
        public static let settings = FSAccessibilityID("s02.settings")
        public static let art = FSAccessibilityID("s02.art")
        public static let cookingNow = FSAccessibilityID("s02.cooking-now")
        public static let overviewHeading = FSAccessibilityID("s02.overview-heading")
        public static let banner = FSAccessibilityID("s02.banner")
        public static let calm = FSAccessibilityID("s02.calm")
        public static let cardExpiring = FSAccessibilityID("s02.card-expiring")
        public static let cardLow = FSAccessibilityID("s02.card-low")
        public static let cardAlmost = FSAccessibilityID("s02.card-almost")
        public static let cookNext = FSAccessibilityID("s02.cook-next")
        public static let month = FSAccessibilityID("s02.month")
        public static let add = FSAccessibilityID("s02.add")
        public static let tabs = FSAccessibilityID("s02.tabs")
        public static let empty = FSAccessibilityID("s02.empty")
    }
    /// The elements of S03.
    public enum S03 {
        public static let title = FSAccessibilityID("s03.title")
        public static let dismiss = FSAccessibilityID("s03.dismiss")
        public static let art = FSAccessibilityID("s03.art")
        public static let name = FSAccessibilityID("s03.name")
        public static let category = FSAccessibilityID("s03.category")
        public static let owned = FSAccessibilityID("s03.owned")
        public static let quantity = FSAccessibilityID("s03.quantity")
        public static let unit = FSAccessibilityID("s03.unit")
        public static let zone = FSAccessibilityID("s03.zone")
        public static let date = FSAccessibilityID("s03.date")
        public static let notes = FSAccessibilityID("s03.notes")
        public static let save = FSAccessibilityID("s03.save")
        public static let usedUp = FSAccessibilityID("s03.used-up")
        public static let thrownAway = FSAccessibilityID("s03.thrown-away")
        public static let delete = FSAccessibilityID("s03.delete")
        public static let removalNote = FSAccessibilityID("s03.removal-note")
        public static let error = FSAccessibilityID("s03.error")
    }
    /// The elements of S04.
    public enum S04 {
        public static let title = FSAccessibilityID("s04.title")
        public static let back = FSAccessibilityID("s04.back")
        public static let search = FSAccessibilityID("s04.search")
        public static let zoneAll = FSAccessibilityID("s04.zone-all")
        public static let zoneFridge = FSAccessibilityID("s04.zone-fridge")
        public static let zonePantry = FSAccessibilityID("s04.zone-pantry")
        public static let zoneFreezer = FSAccessibilityID("s04.zone-freezer")
        public static let cardFilter = FSAccessibilityID("s04.card-filter")
        public static let row = FSAccessibilityID("s04.row")
        public static let dateBadge = FSAccessibilityID("s04.date-badge")
        public static let stockBadge = FSAccessibilityID("s04.stock-badge")
        public static let estimateNote = FSAccessibilityID("s04.estimate-note")
        public static let add = FSAccessibilityID("s04.add")
        public static let empty = FSAccessibilityID("s04.empty")
        public static let noMatch = FSAccessibilityID("s04.no-match")
        public static let tabs = FSAccessibilityID("s04.tabs")
        public static let tabMore = FSAccessibilityID("s04.tab-more")
    }
    /// The elements of S05.
    public enum S05 {
        public static let title = FSAccessibilityID("s05.title")
        public static let back = FSAccessibilityID("s05.back")
        public static let caption = FSAccessibilityID("s05.caption")
        public static let chipReady = FSAccessibilityID("s05.chip-ready")
        public static let chipAlmost = FSAccessibilityID("s05.chip-almost")
        public static let chipSwap = FSAccessibilityID("s05.chip-swap")
        public static let chipAll = FSAccessibilityID("s05.chip-all")
        public static let sectionHeading = FSAccessibilityID("s05.section-heading")
        public static let forYou = FSAccessibilityID("s05.for-you")
        public static let byIngredient = FSAccessibilityID("s05.by-ingredient")
        public static let bySeason = FSAccessibilityID("s05.by-season")
        public static let sort = FSAccessibilityID("s05.sort")
        public static let viewAll = FSAccessibilityID("s05.view-all")
        public static func card(_ recipe: String) -> FSAccessibilityID {
            FSAccessibilityID("s05.card-\(recipe)")
        }
        public static func tier(_ recipe: String) -> FSAccessibilityID {
            FSAccessibilityID("s05.tier-\(recipe)")
        }
        public static func status(_ recipe: String) -> FSAccessibilityID {
            FSAccessibilityID("s05.status-\(recipe)")
        }
        public static let savedMark = FSAccessibilityID("s05.saved-mark")
        public static let add = FSAccessibilityID("s05.add")
        public static let empty = FSAccessibilityID("s05.empty")
    }
    /// The elements of S06.
    public enum S06 {
        public static let hero = FSAccessibilityID("s06.hero")
        public static let back = FSAccessibilityID("s06.back")
        public static let heart = FSAccessibilityID("s06.heart")
        public static let share = FSAccessibilityID("s06.share")
        public static let title = FSAccessibilityID("s06.title")
        public static let tier = FSAccessibilityID("s06.tier")
        public static let status = FSAccessibilityID("s06.status")
        public static let meta = FSAccessibilityID("s06.meta")
        public static let servings = FSAccessibilityID("s06.servings")
        public static let tabIngredients = FSAccessibilityID("s06.tab-ingredients")
        public static let tabSteps = FSAccessibilityID("s06.tab-steps")
        public static let addSymbol = FSAccessibilityID("s06.add-symbol")
        public static func line(_ ingredient: String) -> FSAccessibilityID {
            FSAccessibilityID("s06.line-\(ingredient)")
        }
        public static func add(_ ingredient: String) -> FSAccessibilityID {
            FSAccessibilityID("s06.add-\(ingredient)")
        }
        public static func step(_ n: Int) -> FSAccessibilityID {
            FSAccessibilityID("s06.step-\(n)")
        }
        public static func stepTimer(_ n: Int) -> FSAccessibilityID {
            FSAccessibilityID("s06.step-timer-\(n)")
        }
        public static let start = FSAccessibilityID("s06.start")
        public static let startOver = FSAccessibilityID("s06.start-over")
        public static let error = FSAccessibilityID("s06.error")
    }
    /// The elements of S07.
    public enum S07 {
        public static let title = FSAccessibilityID("s07.title")
        public static let back = FSAccessibilityID("s07.back")
        public static let menu = FSAccessibilityID("s07.menu")
        public static let card = FSAccessibilityID("s07.card")
        public static let strip = FSAccessibilityID("s07.strip")
        public static let picture = FSAccessibilityID("s07.picture")
        public static let heading = FSAccessibilityID("s07.heading")
        public static let instruction = FSAccessibilityID("s07.instruction")
        public static func chip(_ ingredient: String) -> FSAccessibilityID {
            FSAccessibilityID("s07.chip-\(ingredient)")
        }
        public static let timer = FSAccessibilityID("s07.timer")
        public static let timerStart = FSAccessibilityID("s07.timer-start")
        public static let timerPlus = FSAccessibilityID("s07.timer-plus")
        public static let timerCancel = FSAccessibilityID("s07.timer-cancel")
        public static let timerDismiss = FSAccessibilityID("s07.timer-dismiss")
        public static let notice = FSAccessibilityID("s07.notice")
        public static let banner = FSAccessibilityID("s07.banner")
        public static let previous = FSAccessibilityID("s07.previous")
        public static let next = FSAccessibilityID("s07.next")
        public static let error = FSAccessibilityID("s07.error")
    }
    /// The elements of S08.
    public enum S08 {
        public static let title = FSAccessibilityID("s08.title")
        public static let close = FSAccessibilityID("s08.close")
        public static let summary = FSAccessibilityID("s08.summary")
        public static let servings = FSAccessibilityID("s08.servings")
        public static let quantitiesHeading = FSAccessibilityID("s08.quantities-heading")
        public static func line(_ ingredient: String) -> FSAccessibilityID {
            FSAccessibilityID("s08.line-\(ingredient)")
        }
        public static let update = FSAccessibilityID("s08.update")
    }
    /// The elements of S09.
    public enum S09 {
        public static let title = FSAccessibilityID("s09.title")
        public static let close = FSAccessibilityID("s09.close")
        public static let intro = FSAccessibilityID("s09.intro")
        public static let original = FSAccessibilityID("s09.original")
        public static func member(_ ingredient: String) -> FSAccessibilityID {
            FSAccessibilityID("s09.member-\(ingredient)")
        }
        public static let decline = FSAccessibilityID("s09.decline")
        public static let why = FSAccessibilityID("s09.why")
        public static let use = FSAccessibilityID("s09.use")
    }
    /// The elements of S12.
    public enum S12 {
        public static let title = FSAccessibilityID("s12.title")
        public static let header = FSAccessibilityID("s12.header")
        public static let row = FSAccessibilityID("s12.row")
        public static let check = FSAccessibilityID("s12.check")
        public static let tips = FSAccessibilityID("s12.tips")
        public static let findRecipes = FSAccessibilityID("s12.find-recipes")
        public static let allClear = FSAccessibilityID("s12.all-clear")
    }
    /// The elements of S13.
    public enum S13 {
        public static let title = FSAccessibilityID("s13.title")
        public static let reminder = FSAccessibilityID("s13.reminder")
        public static let reminderTime = FSAccessibilityID("s13.reminder-time")
        public static let reminderNote = FSAccessibilityID("s13.reminder-note")
        public static let report = FSAccessibilityID("s13.report")
        public static let about = FSAccessibilityID("s13.about")
        public static let storageZones = FSAccessibilityID("s13.storage-zones")
        public static let units = FSAccessibilityID("s13.units")
        public static let offline = FSAccessibilityID("s13.offline")
        public static let tabs = FSAccessibilityID("s13.tabs")
        public static let tabMore = FSAccessibilityID("s13.tab-more")
        public static let error = FSAccessibilityID("s13.error")
        public static let aboutName = FSAccessibilityID("s13.about-name")
        public static let aboutLine = FSAccessibilityID("s13.about-line")
        public static let aboutPrivacy = FSAccessibilityID("s13.about-privacy")
        public static let aboutSupport = FSAccessibilityID("s13.about-support")
        public static let aboutLicenses = FSAccessibilityID("s13.about-licenses")
    }
    /// The elements of S14.
    public enum S14 {
        public static let title = FSAccessibilityID("s14.title")
        public static let subtitle = FSAccessibilityID("s14.subtitle")
        public static func section(_ category: String) -> FSAccessibilityID {
            FSAccessibilityID("s14.section-\(category)")
        }
        public static func tile(_ ingredient: String) -> FSAccessibilityID {
            FSAccessibilityID("s14.tile-\(ingredient)")
        }
        public static let reminder = FSAccessibilityID("s14.reminder")
        public static let reminderNote = FSAccessibilityID("s14.reminder-note")
        public static let add = FSAccessibilityID("s14.add")
        public static let skip = FSAccessibilityID("s14.skip")
    }
    /// The elements of S15.
    public enum S15 {
        public static let title = FSAccessibilityID("s15.title")
        public static let done = FSAccessibilityID("s15.done")
        public static let search = FSAccessibilityID("s15.search")
        public static func category(_ id: String) -> FSAccessibilityID {
            FSAccessibilityID("s15.category-\(id)")
        }
        public static func row(_ ingredient: String) -> FSAccessibilityID {
            FSAccessibilityID("s15.row-\(ingredient)")
        }
        public static let addedMark = FSAccessibilityID("s15.added-mark")
        public static let ownItem = FSAccessibilityID("s15.own-item")
        public static let noMatch = FSAccessibilityID("s15.no-match")
    }
    /// The elements of S16.
    public enum S16 {
        public static let title = FSAccessibilityID("s16.title")
        public static let header = FSAccessibilityID("s16.header")
        public static func row(_ ingredient: String) -> FSAccessibilityID {
            FSAccessibilityID("s16.row-\(ingredient)")
        }
        public static func include(_ ingredient: String) -> FSAccessibilityID {
            FSAccessibilityID("s16.include-\(ingredient)")
        }
        public static func step(_ ingredient: String) -> FSAccessibilityID {
            FSAccessibilityID("s16.step-\(ingredient)")
        }
        public static func usedUp(_ ingredient: String) -> FSAccessibilityID {
            FSAccessibilityID("s16.used-up-\(ingredient)")
        }
        public static let update = FSAccessibilityID("s16.update")
        public static let skip = FSAccessibilityID("s16.skip")
        public static let empty = FSAccessibilityID("s16.empty")
        public static let error = FSAccessibilityID("s16.error")
        public static let toast = FSAccessibilityID("s16.toast")
    }
    /// The elements of S17.
    public enum S17 {
        public static let title = FSAccessibilityID("s17.title")
        public static let used = FSAccessibilityID("s17.used")
        public static let thrown = FSAccessibilityID("s17.thrown")
        public static let note = FSAccessibilityID("s17.note")
    }
    /// The elements of S18.
    public enum S18 {
        public static let title = FSAccessibilityID("s18.title")
        public static let body = FSAccessibilityID("s18.body")
        public static let art = FSAccessibilityID("s18.art")
        public static let retry = FSAccessibilityID("s18.retry")
        public static let report = FSAccessibilityID("s18.report")
        public static let still = FSAccessibilityID("s18.still")
    }
    /// The elements of S19.
    public enum S19 {
        public static let title = FSAccessibilityID("s19.title")
        public static let intro = FSAccessibilityID("s19.intro")
        public static let disclosure = FSAccessibilityID("s19.disclosure")
        public static let note = FSAccessibilityID("s19.note")
        public static let reportText = FSAccessibilityID("s19.report-text")
        public static let loading = FSAccessibilityID("s19.loading")
        public static let send = FSAccessibilityID("s19.send")
        public static let result = FSAccessibilityID("s19.result")
        public static let unavailable = FSAccessibilityID("s19.unavailable")
        public static let copy = FSAccessibilityID("s19.copy")
    }
}
