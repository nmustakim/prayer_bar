import SwiftUI

enum Lang: String, CaseIterable, Codable, Identifiable {
    case en, bn, ar

    var id: String { rawValue }
    var locale: Locale { Locale(identifier: rawValue) }
    var rtl: Bool { self == .ar }

    var native: String {
        switch self {
        case .en: "English"
        case .bn: "বাংলা"
        case .ar: "العربية"
        }
    }
}

/// In-app translations. Keys are the English text; missing keys fall back to English.
enum L {
    static var lang: Lang { Prefs.shared.lang }

    static func t(_ key: String, _ args: CVarArg...) -> String {
        var text = key
        if lang != .en, let pair = table[key] { text = pair[lang == .bn ? 0 : 1] }
        return digits(args.isEmpty ? text : String(format: text, arguments: args))
    }

    /// Western digits to Bengali or Arabic-Indic digits for the current language.
    static func digits(_ s: String) -> String {
        let zero: [Character]
        switch lang {
        case .en: return s
        case .bn: zero = Array("০১২৩৪৫৬৭৮৯")
        case .ar: zero = Array("٠١٢٣٤٥٦٧٨٩")
        }
        return String(s.map { c in
            guard let v = c.asciiValue, v >= 48, v <= 57 else { return c }
            return zero[Int(v) - 48]
        })
    }

    private static let table: [String: [String]] = [
        "Fajr": ["ফজর", "الفجر"], "Sunrise": ["সূর্যোদয়", "الشروق"], "Dhuha": ["চাশত", "الضحى"],
        "Overhead Sun": ["সূর্য মাথার উপরে", "الاستواء"], "Dhuhr": ["যোহর", "الظهر"], "Asr": ["আসর", "العصر"],
        "Sunset": ["সূর্যাস্ত", "الغروب"], "Maghrib": ["মাগরিব", "المغرب"], "Isha": ["ইশা", "العشاء"],
        "Tahajjud": ["তাহাজ্জুদ", "التهجد"], "Suhur": ["সাহরি", "السحور"], "Iftar": ["ইফতার", "الإفطار"],
        "no prayer": ["নামাজ নিষিদ্ধ", "وقت النهي"],
        "until %@ at %@": ["%@ শুরু — %@", "حتى %@ في %@"],
        "%@ in %@": ["%@ %@ পরে", "%@ بعد %@"],
        "Today": ["আজ", "اليوم"], "Previous day": ["আগের দিন", "اليوم السابق"], "Next day": ["পরের দিন", "اليوم التالي"],
        "Settings": ["সেটিংস", "الإعدادات"], "Qibla": ["কিবলা", "القبلة"], "Qibla %d°": ["কিবলা %d°", "القبلة %d°"],
        "Clockwise from true north, as seen from %@": ["প্রকৃত উত্তর থেকে ঘড়ির কাঁটার দিকে, %@ থেকে", "باتجاه عقارب الساعة من الشمال الحقيقي، من %@"],
        "N": ["উ", "ش"], "Monthly timetable": ["মাসিক সময়সূচি", "الجدول الشهري"],
        "Islamic dates": ["ইসলামি তারিখ", "التواريخ الهجرية"], "Language": ["ভাষা", "اللغة"],
        "Open PrayerBar": ["PrayerBar খুলুন", "افتح PrayerBar"], "Quit": ["বন্ধ করুন", "إنهاء"],
        "Day": ["দিন", "اليوم"], "Export CSV…": ["CSV এক্সপোর্ট…", "تصدير CSV…"], "Done": ["সম্পন্ন", "تم"],
        "Upcoming": ["আসন্ন", "القادمة"], "Ramadan begins": ["রমজান শুরু", "بداية رمضان"],
        "Laylat al-Qadr": ["লাইলাতুল কদর", "ليلة القدر"], "Eid al-Fitr": ["ঈদুল ফিতর", "عيد الفطر"],
        "Day of Arafah": ["আরাফার দিন", "يوم عرفة"], "Eid al-Adha": ["ঈদুল আযহা", "عيد الأضحى"],
        "Islamic New Year": ["ইসলামি নববর্ষ", "رأس السنة الهجرية"], "Ashura": ["আশুরা", "عاشوراء"],
        "in %d days": ["%d দিন পরে", "بعد %d أيام"], "Ramadan day %d": ["রমজানের %dতম দিন", "اليوم %d من رمضان"],
        "Suhur ends in": ["সাহরি শেষ হতে", "ينتهي السحور بعد"], "Iftar in": ["ইফতার হতে", "الإفطار بعد"],
        "Location": ["অবস্থান", "الموقع"], "Current": ["বর্তমান", "الحالي"], "Search city": ["শহর খুঁজুন", "ابحث عن مدينة"],
        "Type, then press Return": ["লিখে Return চাপুন", "اكتب ثم اضغط Return"],
        "Use my location": ["আমার অবস্থান ব্যবহার করুন", "استخدم موقعي"],
        "Save this place": ["এই স্থান সংরক্ষণ করুন", "احفظ هذا المكان"],
        "Saved places": ["সংরক্ষিত স্থান", "الأماكن المحفوظة"], "Remove %@": ["%@ মুছুন", "إزالة %@"],
        "General": ["সাধারণ", "عام"], "Open at login": ["লগইনে চালু করুন", "فتح عند تسجيل الدخول"],
        "Method": ["পদ্ধতি", "الطريقة"], "Hanafi": ["হানাফি", "حنفي"],
        "Shafi, Maliki, Hanbali": ["শাফেয়ি, মালিকি, হাম্বলি", "شافعي، مالكي، حنبلي"],
        "Custom angles": ["কাস্টম কোণ", "زوايا مخصصة"], "Fajr angle: %.1f°": ["ফজরের কোণ: %.1f°", "زاوية الفجر: %.1f°"],
        "Isha angle: %.1f°": ["ইশার কোণ: %.1f°", "زاوية العشاء: %.1f°"],
        "Adjust minutes": ["মিনিট সমন্বয়", "تعديل الدقائق"], "%@: %d min": ["%@: %d মিনিট", "%@: %d د"],
        "Hijri date": ["হিজরি তারিখ", "التاريخ الهجري"], "Offset: %d days": ["সমন্বয়: %d দিন", "الفرق: %d أيام"],
        "Prayer": ["নামাজ", "الصلاة"], "Alerts": ["সতর্কতা", "التنبيهات"], "Notifications": ["নোটিফিকেশন", "الإشعارات"],
        "Notify at prayer time": ["নামাজের সময় জানান", "نبّهني عند وقت الصلاة"],
        "Remind me before": ["আগে মনে করান", "ذكّرني قبل"], "Off": ["বন্ধ", "إيقاف"],
        "%d minutes": ["%d মিনিট", "%d دقيقة"], "Adhan audio": ["আজানের অডিও", "صوت الأذان"],
        "File": ["ফাইল", "الملف"], "System sound": ["সিস্টেম সাউন্ড", "صوت النظام"],
        "Choose audio…": ["অডিও বাছুন…", "اختر ملفاً…"], "Play": ["চালান", "تشغيل"], "Stop": ["থামান", "أوقف"],
        "Reset": ["রিসেট", "إعادة"],
        "Banners are scheduled at least 6 days ahead. Custom audio plays only while PrayerBar is running.": ["অন্তত ৬ দিনের নোটিফিকেশন আগে থেকে সাজানো থাকে। নিজস্ব অডিও কেবল PrayerBar চালু থাকলে বাজে।", "تُجدول التنبيهات ٦ أيام على الأقل مقدماً. الصوت المخصص يعمل فقط أثناء تشغيل PrayerBar."],
        "Hijri calendar": ["হিজরি ক্যালেন্ডার", "التقويم الهجري"], "Tasbih": ["তাসবিহ", "المسبحة"],
        "Prayer windows (minutes)": ["নামাজের সময়সীমা (মিনিট)", "أوقات النهي والضحى (دقائق)"],
        "Calculated (Umm al-Qura). Confirm dates with your local moon sighting.": ["হিসাবকৃত (উম্মুল কুরা)। স্থানীয় চাঁদ দেখার সাথে মিলিয়ে নিন।", "تواريخ محسوبة (أم القرى). تحقق من رؤية الهلال محلياً."],
        "In Ramadan, click a day to log a fast.": ["রমজানে রোজা লিখতে দিনে ক্লিক করুন।", "في رمضان، انقر على اليوم لتسجيل الصيام."],
        "Count": ["গণনা", "عدّ"], "Undo": ["ফিরিয়ে নিন", "تراجع"], "Target: %d": ["লক্ষ্য: %d", "الهدف: %d"],
        "Appearance": ["চেহারা", "المظهر"],
        "Theme": ["থিম", "السمة"],
        "System": ["সিস্টেম", "النظام"],
        "Light": ["লাইট", "فاتح"],
        "Dark": ["ডার্ক", "داكن"],
        "Accent": ["রং", "اللون"],
        "Blue": ["নীল", "أزرق"],
        "Gold": ["সোনালি", "ذهبي"],
        "Green": ["সবুজ", "أخضر"],
        "Menu bar": ["মেনু বার", "شريط القوائم"],
        "Countdown": ["কাউন্টডাউন", "العد التنازلي"],
        "Prayer time": ["নামাজের সময়", "وقت الصلاة"],
        "Icon only": ["শুধু আইকন", "الأيقونة فقط"],
        "Quran": ["কুরআন", "القرآن"],
        "Kaaba": ["কাবা", "الكعبة"],
        "Bearing is from true north, not magnetic. A Mac has no live compass.": ["দিক প্রকৃত উত্তর থেকে, চৌম্বক উত্তর নয়। Mac-এ লাইভ কম্পাস নেই।", "الاتجاه من الشمال الحقيقي لا المغناطيسي. لا توجد بوصلة حية في Mac."],
        "Morning": ["সকাল", "الصباح"],
        "Evening": ["সন্ধ্যা", "المساء"],
        "Your own dhikr": ["নিজের যিকির", "ذكرك الخاص"],
        "Add": ["যোগ করুন", "إضافة"],
        "Delete": ["মুছুন", "حذف"],
        "Search surah": ["সূরা খুঁজুন", "ابحث عن سورة"],
        "Text size": ["লেখার আকার", "حجم الخط"],
        "Last read: %@": ["শেষ পড়া: %@", "آخر قراءة: %@"],
        "Bookmarks": ["বুকমার্ক", "العلامات"],
        "Ramadan": ["রমজান", "رمضان"],
        "Fasted today": ["আজ রোজা রেখেছি", "صمت اليوم"],
        "Fasts logged: %d": ["রোজা: %d", "أيام الصيام: %d"],
        "Ayahs today: %d / %d": ["আজ আয়াত: %d / %d", "آيات اليوم: %d / %d"],
        "Daily goal: %d ayahs": ["দৈনিক লক্ষ্য: %d আয়াত", "الهدف اليومي: %d آية"],
        "Dhikr today: %d": ["আজকের যিকির: %d", "أذكار اليوم: %d"],
        "Import Adhkar…": ["আযকার ইমপোর্ট…", "استيراد الأذكار…"],
        "Import translation…": ["অনুবাদ ইমপোর্ট…", "استيراد الترجمة…"],
        "Prayer tracker": ["নামাজ ট্র্যাকার", "متابعة الصلاة"], "Prayed": ["পড়েছি", "صليت"], "Missed": ["পড়া হয়নি", "فاتتني"],
        "Excused": ["মাজুর", "معذور"], "Clear": ["মুছুন", "مسح"], "Show Excused": ["মাজুর অপশন দেখান", "إظهار خيار المعذور"],
        "Show streak": ["ধারাবাহিকতা দেখান", "إظهار التتابع"], "Streak: %d days": ["ধারাবাহিক: %d দিন", "التتابع: %d أيام"],
        "Last %d days: %d%%": ["গত %d দিন: %d%%", "آخر %d يوماً: %d%%"],
        "In %d minutes, %@": ["%d মিনিট পরে, %@", "بعد %d دقيقة، %@"], "It's time, %@": ["সময় হয়েছে, %@", "حان الوقت، %@"],
        "Finding your location…": ["আপনার অবস্থান খোঁজা হচ্ছে…", "جارٍ تحديد موقعك…"],
        "Location is off. Allow it in System Settings, or search for a city.": ["লোকেশন বন্ধ। সিস্টেম সেটিংসে অনুমতি দিন বা শহর খুঁজুন।", "الموقع متوقف. اسمح به من إعدادات النظام أو ابحث عن مدينة."],
        "Couldn't detect your location. Search for a city instead.": ["অবস্থান পাওয়া যায়নি। বরং শহর খুঁজুন।", "تعذر تحديد موقعك. ابحث عن مدينة بدلاً من ذلك."],
        "City not found. Check the spelling and your connection.": ["শহর পাওয়া যায়নি। বানান ও ইন্টারনেট দেখুন।", "لم يتم العثور على المدينة. تحقق من الإملاء والاتصال."],
        "Before sunset": ["সূর্যাস্তের আগে", "قبيل الغروب"],
        "Exact sunset": ["সূর্যাস্ত", "الغروب"],
    ]
}

struct Localized: ViewModifier {
    func body(content: Content) -> some View {
        content
            .tint(Color(hex: UInt(Prefs.shared.accent)))
            .onChange(of: Prefs.shared.appearance, initial: true) { _, mode in
                NSApp.appearance = mode == 0 ? nil : NSAppearance(named: mode == 1 ? .aqua : .darkAqua)
            }
            .environment(\.locale, L.lang.locale)
            .environment(\.layoutDirection, L.lang.rtl ? .rightToLeft : .leftToRight)
            .animation(.easeInOut(duration: 0.25), value: L.lang)
    }
}

extension View {
    func localized() -> some View { modifier(Localized()) }
}
