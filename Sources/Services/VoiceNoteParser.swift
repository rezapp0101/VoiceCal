import Foundation

/// 100% offline natural-language date, time, lead-time, and title parser
/// supporting Persian (fa-IR) and German (de-DE) Gregorian calendar phrases.
enum VoiceNoteParser {

    static func parse(
        transcript: String,
        locale: VoiceLanguage,
        now: Date = Date(),
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> ParsedVoiceDraft {
        let normalizedOriginal = normalizeText(transcript)
        let lower = normalizedOriginal.lowercased()
        var working = lower
        var matched: [String] = []

        var targetDateComponents = calendar.dateComponents([.year, .month, .day], from: now)
        var hasExplicitDate = false
        var hasExplicitTime = false
        var hour: Int?
        var minute: Int = 0
        var leadMinutes: Int?

        // 1. Parse reminder lead time first so "10 minuten vorher" / "۱۰ دقیقه قبل" doesn't collide with time.
        if let leadResult = extractLeadTime(from: working) {
            leadMinutes = leadResult.minutes
            working = replaceFirst(in: working, range: leadResult.range, with: " ")
            matched.append(leadResult.label)
        }

        // 2. Parse explicit numeric dates (YYYY-MM-DD, DD.MM.YYYY, DD.MM., DD/MM)
        if let numericDate = extractNumericDate(from: working, now: now, calendar: calendar) {
            targetDateComponents.year = numericDate.year
            targetDateComponents.month = numericDate.month
            targetDateComponents.day = numericDate.day
            hasExplicitDate = true
            working = replaceFirst(in: working, range: numericDate.range, with: " ")
            matched.append(numericDate.label)
        }

        // 3. Parse named Gregorian months (German & Persian transliterations)
        if !hasExplicitDate, let monthDate = extractNamedMonthDate(from: working, now: now, calendar: calendar) {
            targetDateComponents.year = monthDate.year
            targetDateComponents.month = monthDate.month
            targetDateComponents.day = monthDate.day
            hasExplicitDate = true
            working = replaceFirst(in: working, range: monthDate.range, with: " ")
            matched.append(monthDate.label)
        }

        // 4. Parse relative dates ("in 3 Tagen", "۳ روز دیگه", "پس‌فردا", "übermorgen", "فردا", "morgen", "امروز", "heute")
        if !hasExplicitDate, let relDate = extractRelativeDate(from: working, now: now, calendar: calendar) {
            targetDateComponents = calendar.dateComponents([.year, .month, .day], from: relDate.date)
            hasExplicitDate = true
            working = replaceFirst(in: working, range: relDate.range, with: " ")
            matched.append(relDate.label)
        }

        // 5. Parse weekday names (Persian & German)
        if !hasExplicitDate, let wdDate = extractWeekdayDate(from: working, now: now, calendar: calendar) {
            targetDateComponents = calendar.dateComponents([.year, .month, .day], from: wdDate.date)
            hasExplicitDate = true
            working = replaceFirst(in: working, range: wdDate.range, with: " ")
            matched.append(wdDate.label)
        }

        // 6. Parse time expressions (German & Persian & universal HH:mm)
        if let timeResult = extractTime(from: working) {
            hour = timeResult.hour
            minute = timeResult.minute
            hasExplicitTime = true
            working = replaceFirst(in: working, range: timeResult.range, with: " ")
            matched.append(timeResult.label)
        }

        // 7. Build final Gregorian Date
        if let h = hour {
            targetDateComponents.hour = h
            targetDateComponents.minute = minute
            targetDateComponents.second = 0
        } else {
            // Default to 09:00 for a future/explicit date without explicit time, or next full hour for today.
            if hasExplicitDate {
                targetDateComponents.hour = 9
                targetDateComponents.minute = 0
                targetDateComponents.second = 0
            } else {
                let nextHour = calendar.date(byAdding: .hour, value: 1, to: now) ?? now
                let comps = calendar.dateComponents([.year, .month, .day, .hour], from: nextHour)
                targetDateComponents = comps
                targetDateComponents.minute = 0
                targetDateComponents.second = 0
            }
        }

        var eventDate = calendar.date(from: targetDateComponents) ?? now

        // If user said only a time (no explicit date) and that time already passed today, move to tomorrow.
        if !hasExplicitDate && hasExplicitTime && eventDate < now {
            eventDate = calendar.date(byAdding: .day, value: 1, to: eventDate) ?? eventDate
        }

        // 8. Clean up filler command words to produce a crisp title
        let cleanedTitle = cleanTitle(from: working, fallback: normalizedOriginal, locale: locale)

        return ParsedVoiceDraft(
            title: cleanedTitle,
            notes: normalizedOriginal,
            eventDate: eventDate,
            hasExplicitDate: hasExplicitDate,
            hasExplicitTime: hasExplicitTime,
            isAllDay: false,
            reminderLeadMinutes: leadMinutes,
            voiceLocale: locale,
            originalTranscript: transcript.trimmingCharacters(in: .whitespacesAndNewlines),
            matchedSummary: matched
        )
    }

    // MARK: - Normalization

    static func normalizeText(_ input: String) -> String {
        var s = input.trimmingCharacters(in: .whitespacesAndNewlines)

        // Normalize Persian & Arabic-Indic digits to ASCII 0-9
        let digitMap: [Character: Character] = [
            "۰": "0", "۱": "1", "۲": "2", "۳": "3", "۴": "4",
            "۵": "5", "۶": "6", "۷": "7", "۸": "8", "۹": "9",
            "٠": "0", "١": "1", "٢": "2", "٣": "3", "٤": "4",
            "٥": "5", "٦": "6", "٧": "7", "٨": "8", "٩": "9"
        ]
        s = String(s.map { digitMap[$0] ?? $0 })

        // Normalize Arabic variants of Persian letters and ZWNJ
        s = s
            .replacingOccurrences(of: "ي", with: "ی")
            .replacingOccurrences(of: "ك", with: "ک")
            .replacingOccurrences(of: "ة", with: "ه")
            .replacingOccurrences(of: "\u{200C}", with: " ")

        // Replace basic Persian & German word numbers when used with units
        let wordReplacements: [(String, String)] = [
            ("پانزده", "15"),
            ("چهارده", "14"),
            ("سیزده", "13"),
            ("دوازده", "12"),
            ("یازده", "11"),
            ("بیست", "20"),
            ("چهار", "4"),
            ("پنج", "5"),
            ("هفت", "7"),
            ("هشت", "8"),
            ("یک", "1"),
            ("دو", "2"),
            ("سه", "3"),
            ("شش", "6"),
            ("نه", "9"),
            ("ده", "10"),
            ("zwölf", "12"),
            ("zwoelf", "12"),
            ("elf", "11"),
            ("zehn", "10"),
            ("neun", "9"),
            ("acht", "8"),
            ("sieben", "7"),
            ("sechs", "6"),
            ("fünf", "5"),
            ("fuenf", "5"),
            ("vier", "4"),
            ("drei", "3"),
            ("zwei", "2"),
            ("einen", "1"),
            ("eine", "1"),
            ("ein", "1")
        ]
        // Only apply word-to-number when followed by time/date units to avoid corrupting normal words
        for (word, digit) in wordReplacements {
            let escaped = NSRegularExpression.escapedPattern(for: word)
            let unitPattern = "(?<!\\p{L})\(escaped)(?=\\s+(?:روز|هفته|ماه|ساعت|دقیقه|و\\s*نیم|و\\s*ربع|صبح|عصر|شب|tag|tage|tagen|woche|wochen|stunde|stunden|minute|minuten|uhr|vorher))"
            s = replaceRegex(in: s, pattern: unitPattern, template: digit)
        }

        // Collapse multiple spaces
        s = replaceRegex(in: s, pattern: "\\s+", template: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return s
    }

    // MARK: - Lead Time Extraction

    private static func extractLeadTime(from text: String) -> (minutes: Int, range: Range<String.Index>, label: String)? {
        let rules: [(String, Int)] = [
            // Persian: "10 دقیقه قبل", "1 ساعت قبل", "2 روز قبل"
            ("(\\d{1,3})\\s*دقیقه\\s*(?:قبل|زودتر|پیش)", 1),
            ("(\\d{1,2})\\s*ساعت\\s*(?:قبل|زودتر|پیش)", 60),
            ("(\\d{1,2})\\s*روز\\s*(?:قبل|زودتر|پیش)", 1440),
            // German: "10 minuten vorher", "1 stunde vorher", "1 tag vorher"
            ("(\\d{1,3})\\s*(?:minuten|minute|min\\.?)\\s*(?:vorher|davor)", 1),
            ("(\\d{1,2})\\s*(?:stunden|stunde|std\\.?)\\s*(?:vorher|davor)", 60),
            ("(\\d{1,2})\\s*(?:tagen|tage|tag)\\s*(?:vorher|davor)", 1440),
            // English fallback
            ("(\\d{1,3})\\s*(?:minutes|minute|mins|min)\\s*before", 1),
            ("(\\d{1,2})\\s*(?:hours|hour|hrs|hr)\\s*before", 60),
            ("(\\d{1,2})\\s*(?:days|day)\\s*before", 1440)
        ]

        for (pattern, multiplier) in rules {
            if let match = firstRegexMatch(in: text, pattern: pattern),
               let valueStr = match.groups.first,
               let value = Int(valueStr), value > 0 {
                return (value * multiplier, match.range, match.fullText)
            }
        }
        return nil
    }

    // MARK: - Explicit Numeric Dates

    private static func extractNumericDate(
        from text: String,
        now: Date,
        calendar: Calendar
    ) -> (year: Int, month: Int, day: Int, range: Range<String.Index>, label: String)? {
        let currentYear = calendar.component(.year, from: now)

        // ISO: 2026-12-25 or 2026/12/25
        if let m = firstRegexMatch(in: text, pattern: "(?<!\\d)(\\d{4})[-/](\\d{1,2})[-/](\\d{1,2})(?!\\d)"),
           let y = Int(m.groups[0]), let mo = Int(m.groups[1]), let d = Int(m.groups[2]),
           isValidDate(year: y, month: mo, day: d, calendar: calendar) {
            return (y, mo, d, m.range, m.fullText)
        }

        // German / European: 25.12.2026 or 25.12. or 25.12
        if let m = firstRegexMatch(in: text, pattern: "(?:am\\s+|تاریخ\\s+)?(?<!\\d)(\\d{1,2})\\.(\\d{1,2})(?:\\.(\\d{2,4}))?(?:\\.)?(?!\\d)"),
           !text[..<m.range.lowerBound].trimmingCharacters(in: .whitespaces).hasSuffix("ساعت"),
           let d = Int(m.groups[0]), let mo = Int(m.groups[1]) {
            var y = currentYear
            if m.groups.count > 2, !m.groups[2].isEmpty, let parsedY = Int(m.groups[2]) {
                y = parsedY < 100 ? (2000 + parsedY) : parsedY
            } else if let candidate = calendar.date(from: DateComponents(year: y, month: mo, day: d)),
                      calendar.startOfDay(for: candidate) < calendar.startOfDay(for: now) {
                y += 1
            }
            if isValidDate(year: y, month: mo, day: d, calendar: calendar) {
                return (y, mo, d, m.range, m.fullText)
            }
        }

        // Slash numeric: 25/12/2026 or 25/12
        if let m = firstRegexMatch(in: text, pattern: "(?<!\\d)(\\d{1,2})/(\\d{1,2})(?:/(\\d{2,4}))?(?!\\d)"),
           let first = Int(m.groups[0]), let second = Int(m.groups[1]) {
            let day = first
            let month = second
            var y = currentYear
            if m.groups.count > 2, !m.groups[2].isEmpty, let parsedY = Int(m.groups[2]) {
                y = parsedY < 100 ? (2000 + parsedY) : parsedY
            } else if let candidate = calendar.date(from: DateComponents(year: y, month: month, day: day)),
                      calendar.startOfDay(for: candidate) < calendar.startOfDay(for: now) {
                y += 1
            }
            if isValidDate(year: y, month: month, day: day, calendar: calendar) {
                return (y, month, day, m.range, m.fullText)
            }
        }

        return nil
    }

    // MARK: - Named Gregorian Months

    private static let monthDictionary: [(name: String, month: Int)] = [
        // German
        ("januar", 1), ("jänner", 1), ("februar", 2), ("märz", 3), ("maerz", 3),
        ("april", 4), ("mai", 5), ("juni", 6), ("juli", 7), ("august", 8),
        ("september", 9), ("oktober", 10), ("november", 11), ("dezember", 12),
        // Persian transliterations of Gregorian months
        ("ژانویه", 1), ("فوریه", 2), ("مارس", 3), ("آوریل", 4), ("اپریل", 4),
        ("می", 5), ("ژوئن", 6), ("جون", 6), ("جولای", 7), ("ژوئیه", 7),
        ("آگوست", 8), ("اوت", 8), ("سپتامبر", 9), ("اکتبر", 10), ("نوامبر", 11), ("دسامبر", 12),
        // English fallback
        ("january", 1), ("february", 2), ("march", 3), ("may", 5), ("june", 6),
        ("july", 7), ("october", 10), ("december", 12)
    ]

    private static func extractNamedMonthDate(
        from text: String,
        now: Date,
        calendar: Calendar
    ) -> (year: Int, month: Int, day: Int, range: Range<String.Index>, label: String)? {
        let currentYear = calendar.component(.year, from: now)
        let sortedMonths = monthDictionary.sorted { $0.name.count > $1.name.count }

        for entry in sortedMonths {
            let escaped = NSRegularExpression.escapedPattern(for: entry.name)
            // Pattern: optional prefix + day + month + optional year
            let pattern = "(?:am\\s+|تاریخ\\s+|روز\\s+)?(\\d{1,2})\\.?\\s*\(escaped)(?:\\s+(\\d{4}))?(?!\\p{L})"
            if let m = firstRegexMatch(in: text, pattern: pattern),
               let day = Int(m.groups[0]) {
                var year = currentYear
                if m.groups.count > 1, !m.groups[1].isEmpty, let y = Int(m.groups[1]) {
                    year = y
                } else if let candidate = calendar.date(from: DateComponents(year: year, month: entry.month, day: day)),
                          calendar.startOfDay(for: candidate) < calendar.startOfDay(for: now) {
                    year += 1
                }
                if isValidDate(year: year, month: entry.month, day: day, calendar: calendar) {
                    return (year, entry.month, day, m.range, m.fullText)
                }
            }
        }
        return nil
    }

    // MARK: - Relative Dates

    private static func extractRelativeDate(
        from text: String,
        now: Date,
        calendar: Calendar
    ) -> (date: Date, range: Range<String.Index>, label: String)? {
        // Multi-day/week/month offsets
        let offsetRules: [(String, Calendar.Component, Int)] = [
            ("(\\d{1,3})\\s*روز\\s*(?:دیگه|دیگر|بعد|آینده)", .day, 1),
            ("(\\d{1,2})\\s*هفته\\s*(?:دیگه|دیگر|بعد|آینده)", .day, 7),
            ("(\\d{1,2})\\s*ماه\\s*(?:دیگه|دیگر|بعد|آینده)", .month, 1),
            ("in\\s+(\\d{1,3})\\s*(?:tagen|tage|tag)", .day, 1),
            ("in\\s+(\\d{1,2})\\s*(?:wochen|woche)", .day, 7),
            ("in\\s+(\\d{1,2})\\s*(?:monaten|monate|monat)", .month, 1),
            ("in\\s+(\\d{1,3})\\s*(?:days|day)", .day, 1),
            ("in\\s+(\\d{1,2})\\s*(?:weeks|week)", .day, 7)
        ]

        for (pattern, component, multiplier) in offsetRules {
            if let m = firstRegexMatch(in: text, pattern: pattern),
               let n = Int(m.groups[0]), n > 0,
               let target = calendar.date(byAdding: component, value: n * multiplier, to: now) {
                return (target, m.range, m.fullText)
            }
        }

        // Fixed relative keywords (longest first so "پس فردا" beats "فردا", "übermorgen" beats "morgen")
        let fixedRules: [(String, Calendar.Component, Int)] = [
            ("پس فردا", .day, 2),
            ("پسفردا", .day, 2),
            ("هفته دیگه", .day, 7),
            ("هفته دیگر", .day, 7),
            ("هفته بعد", .day, 7),
            ("ماه دیگه", .month, 1),
            ("ماه دیگر", .month, 1),
            ("ماه بعد", .month, 1),
            ("فردا", .day, 1),
            ("امروز", .day, 0),
            ("übermorgen", .day, 2),
            ("uebermorgen", .day, 2),
            ("nächste woche", .day, 7),
            ("naechste woche", .day, 7),
            ("nächsten monat", .month, 1),
            ("naechsten monat", .month, 1),
            ("heute", .day, 0),
            ("tomorrow", .day, 1),
            ("today", .day, 0)
        ]

        for (phrase, component, value) in fixedRules {
            let escaped = NSRegularExpression.escapedPattern(for: phrase)
            let pattern = "(?<!\\p{L})\(escaped)(?!\\p{L})"
            if let m = firstRegexMatch(in: text, pattern: pattern),
               let target = calendar.date(byAdding: component, value: value, to: now) {
                return (target, m.range, m.fullText)
            }
        }

        // German "morgen" (careful: distinguish from "morgens" = in the morning, and "am morgen")
        if let m = firstRegexMatch(in: text, pattern: "(?<!\\p{L})(?<!am\\s)morgen(?!s|\\p{L})"),
           let target = calendar.date(byAdding: .day, value: 1, to: now) {
            return (target, m.range, m.fullText)
        }

        return nil
    }

    // MARK: - Weekdays (1=Sunday ... 7=Saturday in Gregorian Calendar)

    private static let weekdayDictionary: [(name: String, weekday: Int)] = [
        // Persian (longer names first!)
        ("چهارشنبه", 4), ("چهار شنبه", 4),
        ("پنجشنبه", 5), ("پنج شنبه", 5),
        ("سه شنبه", 3), ("سه‌شنبه", 3),
        ("یکشنبه", 1), ("یک شنبه", 1),
        ("دوشنبه", 2), ("دو شنبه", 2),
        ("جمعه", 6),
        ("شنبه", 7),
        // German
        ("donnerstag", 5),
        ("mittwoch", 4),
        ("dienstag", 3),
        ("sonnabend", 7),
        ("samstag", 7),
        ("sonntag", 1),
        ("freitag", 6),
        ("montag", 2),
        // English fallback
        ("wednesday", 4), ("thursday", 5), ("saturday", 7),
        ("tuesday", 3), ("monday", 2), ("friday", 6), ("sunday", 1)
    ]

    private static func extractWeekdayDate(
        from text: String,
        now: Date,
        calendar: Calendar
    ) -> (date: Date, range: Range<String.Index>, label: String)? {
        let sorted = weekdayDictionary.sorted { $0.name.count > $1.name.count }
        let currentWeekday = calendar.component(.weekday, from: now)

        for entry in sorted {
            let escaped = NSRegularExpression.escapedPattern(for: entry.name)
            let pattern = "(?:am\\s+|روز\\s+|nächsten\\s+|naechsten\\s+|این\\s+)?(?<!\\p{L})\(escaped)(?!\\p{L})"
            if let m = firstRegexMatch(in: text, pattern: pattern) {
                var daysAhead = (entry.weekday - currentWeekday + 7) % 7
                if daysAhead == 0 { daysAhead = 7 }
                if let target = calendar.date(byAdding: .day, value: daysAhead, to: now) {
                    return (target, m.range, m.fullText)
                }
            }
        }
        return nil
    }

    // MARK: - Time Extraction

    private static func extractTime(from text: String) -> (hour: Int, minute: Int, range: Range<String.Index>, label: String)? {
        // German "halb 10" -> 09:30
        if let m = firstRegexMatch(in: text, pattern: "(?:um\\s+)?halb\\s+(\\d{1,2})(?!\\d)"),
           let rawH = Int(m.groups[0]), rawH >= 1 && rawH <= 24 {
            let h = (rawH - 1 + 24) % 24
            return (h, 30, m.range, m.fullText)
        }

        // German "viertel nach 9" -> 09:15
        if let m = firstRegexMatch(in: text, pattern: "(?:um\\s+)?viertel\\s+nach\\s+(\\d{1,2})(?!\\d)"),
           let rawH = Int(m.groups[0]), rawH >= 0 && rawH <= 23 {
            return (rawH, 15, m.range, m.fullText)
        }

        // German "viertel vor 10" -> 09:45
        if let m = firstRegexMatch(in: text, pattern: "(?:um\\s+)?viertel\\s+vor\\s+(\\d{1,2})(?!\\d)"),
           let rawH = Int(m.groups[0]), rawH >= 1 && rawH <= 24 {
            let h = (rawH - 1 + 24) % 24
            return (h, 45, m.range, m.fullText)
        }

        // German "um 14 uhr 30" or "14 uhr 30" or "um 14 uhr" or "14:30 uhr"
        if let m = firstRegexMatch(in: text, pattern: "(?:um\\s+)?(\\d{1,2})\\s*uhr(?:\\s*(\\d{1,2}))?(?:\\s*(morgens|vormittags|nachmittags|abends|nachts))?"),
           let rawH = Int(m.groups[0]), rawH >= 0 && rawH <= 23 {
            let min = (m.groups.count > 1 && !m.groups[1].isEmpty) ? (Int(m.groups[1]) ?? 0) : 0
            let period = (m.groups.count > 2) ? m.groups[2] : ""
            let adjustedH = adjustHourForPeriod(rawH, period: period)
            if min >= 0 && min <= 59 {
                return (adjustedH, min, m.range, m.fullText)
            }
        }

        // Persian "ساعت ۱۰ و نیم صبح/عصر/شب" or "ساعت ۱۰ و ربع" or "ساعت ۱۰ و ۲۰ دقیقه" or "ساعت ۱۰"
        if let m = firstRegexMatch(in: text, pattern: "ساعت\\s*(\\d{1,2})(?:[:.](\\d{1,2})|\\s*و\\s*(نیم|ربع|\\d{1,2})(?:\\s*دقیقه)?)?(?:\\s*(صبح|ظهر|عصر|بعدازظهر|بعد از ظهر|شب|بامداد))?"),
           let rawH = Int(m.groups[0]), rawH >= 0 && rawH <= 23 {
            var min = 0
            if m.groups.count > 1, !m.groups[1].isEmpty, let mm = Int(m.groups[1]) {
                min = mm
            } else if m.groups.count > 2, !m.groups[2].isEmpty {
                switch m.groups[2] {
                case "نیم": min = 30
                case "ربع": min = 15
                default: min = Int(m.groups[2]) ?? 0
                }
            }
            let period = m.groups.count > 3 ? m.groups[3] : ""
            let adjustedH = adjustHourForPeriod(rawH, period: period)
            if min >= 0 && min <= 59 {
                return (adjustedH, min, m.range, m.fullText)
            }
        }

        // Standard HH:mm (with optional "um ", "at ", "ساعت ", "uhr", Persian/German period)
        if let m = firstRegexMatch(in: text, pattern: "(?:um\\s+|at\\s+|ساعت\\s+)?(?<!\\d)(\\d{1,2}):(\\d{2})(?:\\s*uhr)?(?:\\s*(صبح|ظهر|عصر|بعدازظهر|شب|am|pm|abends|nachmittags))?(?!\\d)"),
           let rawH = Int(m.groups[0]), let min = Int(m.groups[1]),
           rawH >= 0 && rawH <= 23 && min >= 0 && min <= 59 {
            let period = m.groups.count > 2 ? m.groups[2] : ""
            let adjustedH = adjustHourForPeriod(rawH, period: period)
            return (adjustedH, min, m.range, m.fullText)
        }

        // Named times of day
        let namedTimes: [(String, Int, Int)] = [
            ("نصف شب", 0, 0),
            ("ظهر", 12, 0),
            ("صبح", 8, 0),
            ("عصر", 17, 0),
            ("شب", 20, 0),
            ("mitternacht", 0, 0),
            ("mittag", 12, 0),
            ("morgens", 8, 0),
            ("nachmittags", 16, 0),
            ("abends", 19, 0)
        ]
        for (word, h, min) in namedTimes {
            let escaped = NSRegularExpression.escapedPattern(for: word)
            if let m = firstRegexMatch(in: text, pattern: "(?<!\\p{L})\(escaped)(?!\\p{L})") {
                return (h, min, m.range, m.fullText)
            }
        }

        // Simple German "um 9" (no "uhr")
        if let m = firstRegexMatch(in: text, pattern: "(?<!\\p{L})um\\s+(\\d{1,2})(?!\\d|\\.)"),
           let rawH = Int(m.groups[0]), rawH >= 0 && rawH <= 23 {
            return (rawH, 0, m.range, m.fullText)
        }

        return nil
    }

    private static func adjustHourForPeriod(_ hour: Int, period: String) -> Int {
        switch period {
        case "عصر", "بعدازظهر", "بعد از ظهر", "شب", "nachmittags", "abends", "pm":
            if hour >= 1 && hour <= 11 {
                return hour + 12
            }
            return hour
        case "ظهر":
            if hour >= 1 && hour <= 11 {
                return hour + 12
            }
            return hour
        case "صبح", "بامداد", "morgens", "vormittags", "am":
            if hour == 12 {
                return 0
            }
            return hour
        default:
            return hour
        }
    }

    // MARK: - Title Cleanup

    private static func cleanTitle(from residual: String, fallback: String, locale: VoiceLanguage) -> String {
        var s = residual

        let fillerPhrases: [String] = [
            // Persian command phrases
            "توی تقویمم یادداشت بذار",
            "تو تقویمم یادداشت بذار",
            "در تقویم یادداشت بذار",
            "توی تقویم بذار",
            "تو تقویم بذار",
            "توی تقویم",
            "تو تقویم",
            "در تقویم",
            "بهم یادآوری کن",
            "یادآوری کن",
            "یادم بنداز",
            "یادداشت بذار",
            "یادداشت کن",
            "ثبت کن",
            "لطفاً",
            "لطفا",
            "که",
            "رو",
            "را",
            "در",
            "به",
            "توی",
            "تو",
            // German command phrases
            "erinnere mich daran",
            "erinner mich daran",
            "erinnere mich",
            "erinner mich",
            "trag in meinen kalender ein",
            "in meinen kalender eintragen",
            "in den kalender eintragen",
            "in meinen kalender",
            "im kalender",
            "notiere",
            "notiz",
            "bitte",
            "dass ich",
            "um",
            "am",
            "an"
        ]

        for phrase in fillerPhrases.sorted(by: { $0.count > $1.count }) {
            let escaped = NSRegularExpression.escapedPattern(for: phrase)
            s = replaceRegex(in: s, pattern: "(?<!\\p{L})\(escaped)(?!\\p{L})", template: " ")
        }

        // Remove stray punctuation & whitespace
        s = s.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ",.;:،؛!?-–—\"'«»")))
        s = replaceRegex(in: s, pattern: "\\s+", template: " ").trimmingCharacters(in: .whitespacesAndNewlines)

        if s.isEmpty {
            return fallback.isEmpty ? (locale == .persian ? "یادداشت صوتی" : "Sprachnotiz") : fallback
        }

        // Capitalize first letter nicely for German/Latin titles
        return s.prefix(1).uppercased() + s.dropFirst()
    }

    // MARK: - Regex & Date Helpers

    private struct RegexMatch {
        let range: Range<String.Index>
        let fullText: String
        let groups: [String]
    }

    private static func firstRegexMatch(in text: String, pattern: String) -> RegexMatch? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let nsRange = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: nsRange),
              let swiftRange = Range(match.range, in: text) else {
            return nil
        }
        var groups: [String] = []
        if match.numberOfRanges > 1 {
            for idx in 1..<match.numberOfRanges {
                let gr = match.range(at: idx)
                if gr.location != NSNotFound, let r = Range(gr, in: text) {
                    groups.append(String(text[r]))
                } else {
                    groups.append("")
                }
            }
        }
        return RegexMatch(range: swiftRange, fullText: String(text[swiftRange]), groups: groups)
    }

    private static func replaceRegex(in text: String, pattern: String, template: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return text
        }
        let nsRange = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.stringByReplacingMatches(in: text, options: [], range: nsRange, withTemplate: template)
    }

    private static func replaceFirst(in text: String, range: Range<String.Index>, with replacement: String) -> String {
        var copy = text
        copy.replaceSubrange(range, with: replacement)
        return copy
    }

    private static func isValidDate(year: Int, month: Int, day: Int, calendar: Calendar) -> Bool {
        guard month >= 1 && month <= 12 && day >= 1 && day <= 31 && year >= 2000 && year <= 2100 else {
            return false
        }
        guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day)) else {
            return false
        }
        let check = calendar.dateComponents([.year, .month, .day], from: date)
        return check.year == year && check.month == month && check.day == day
    }
}
