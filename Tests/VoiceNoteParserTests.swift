import XCTest
@testable import VoiceCal

final class VoiceNoteParserTests: XCTestCase {
    private var gregorian: Calendar!
    private var fixedNow: Date!

    override func setUp() {
        super.setUp()
        gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = TimeZone(secondsFromGMT: 0)!
        // Wednesday, 2026-12-23 08:00 UTC
        fixedNow = gregorian.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 8, minute: 0))!
    }

    // MARK: - Persian Tests

    func testPersianTomorrowWithTimeAndDigits() {
        let draft = VoiceNoteParser.parse(
            transcript: "فردا ساعت ۱۰ و نیم یادم بنداز برم دکتر",
            locale: .persian,
            now: fixedNow,
            calendar: gregorian
        )
        let comps = gregorian.dateComponents([.year, .month, .day, .hour, .minute], from: draft.eventDate)
        XCTAssertEqual(comps.year, 2026)
        XCTAssertEqual(comps.month, 12)
        XCTAssertEqual(comps.day, 24)
        XCTAssertEqual(comps.hour, 10)
        XCTAssertEqual(comps.minute, 30)
        XCTAssertTrue(draft.title.contains("دکتر"))
    }

    func testPersianDayAfterTomorrowAfternoon() {
        let draft = VoiceNoteParser.parse(
            transcript: "پس‌فردا ساعت ۵ عصر جلسه با تیم",
            locale: .persian,
            now: fixedNow,
            calendar: gregorian
        )
        let comps = gregorian.dateComponents([.day, .hour, .minute], from: draft.eventDate)
        XCTAssertEqual(comps.day, 25)
        XCTAssertEqual(comps.hour, 17)
        XCTAssertEqual(comps.minute, 0)
        XCTAssertTrue(draft.title.contains("جلسه"))
    }

    func testPersianRelativeDaysAndLeadTime() {
        let draft = VoiceNoteParser.parse(
            transcript: "۳ روز دیگه ساعت ۹ صبح ۳۰ دقیقه قبل قبض رو پرداخت کنم",
            locale: .persian,
            now: fixedNow,
            calendar: gregorian
        )
        let comps = gregorian.dateComponents([.day, .hour, .minute], from: draft.eventDate)
        XCTAssertEqual(comps.day, 26)
        XCTAssertEqual(comps.hour, 9)
        XCTAssertEqual(draft.reminderLeadMinutes, 30)
        XCTAssertTrue(draft.title.contains("قبض"))
    }

    func testPersianExplicitGregorianMonth() {
        let draft = VoiceNoteParser.parse(
            transcript: "۵ ژانویه ساعت ۱۴:۱۵ تمدید قرارداد",
            locale: .persian,
            now: fixedNow,
            calendar: gregorian
        )
        let comps = gregorian.dateComponents([.year, .month, .day, .hour, .minute], from: draft.eventDate)
        XCTAssertEqual(comps.year, 2027)
        XCTAssertEqual(comps.month, 1)
        XCTAssertEqual(comps.day, 5)
        XCTAssertEqual(comps.hour, 14)
        XCTAssertEqual(comps.minute, 15)
    }

    // MARK: - German Tests

    func testGermanTomorrowWithUhr() {
        let draft = VoiceNoteParser.parse(
            transcript: "Morgen um 14 Uhr Zahnarzt Termin",
            locale: .german,
            now: fixedNow,
            calendar: gregorian
        )
        let comps = gregorian.dateComponents([.year, .month, .day, .hour, .minute], from: draft.eventDate)
        XCTAssertEqual(comps.year, 2026)
        XCTAssertEqual(comps.month, 12)
        XCTAssertEqual(comps.day, 24)
        XCTAssertEqual(comps.hour, 14)
        XCTAssertEqual(comps.minute, 0)
        XCTAssertTrue(draft.title.contains("Zahnarzt"))
    }

    func testGermanHalbExpressionAndUebermorgen() {
        let draft = VoiceNoteParser.parse(
            transcript: "Übermorgen halb 10 Meeting mit Alex",
            locale: .german,
            now: fixedNow,
            calendar: gregorian
        )
        let comps = gregorian.dateComponents([.day, .hour, .minute], from: draft.eventDate)
        XCTAssertEqual(comps.day, 25)
        XCTAssertEqual(comps.hour, 9)
        XCTAssertEqual(comps.minute, 30)
        XCTAssertTrue(draft.title.contains("Meeting"))
    }

    func testGermanViertelVorAndWeekday() {
        // fixedNow is Wednesday Dec 23 -> Thursday is Dec 24
        let draft = VoiceNoteParser.parse(
            transcript: "Donnerstag viertel vor 11 Anruf",
            locale: .german,
            now: fixedNow,
            calendar: gregorian
        )
        let comps = gregorian.dateComponents([.day, .hour, .minute], from: draft.eventDate)
        XCTAssertEqual(comps.day, 24)
        XCTAssertEqual(comps.hour, 10)
        XCTAssertEqual(comps.minute, 45)
        XCTAssertEqual(draft.title, "Anruf")
    }

    func testGermanNumericDateAndLeadTime() {
        let draft = VoiceNoteParser.parse(
            transcript: "Am 28.12.2026 um 18:30 Uhr 15 Minuten vorher Rechnung zahlen",
            locale: .german,
            now: fixedNow,
            calendar: gregorian
        )
        let comps = gregorian.dateComponents([.year, .month, .day, .hour, .minute], from: draft.eventDate)
        XCTAssertEqual(comps.year, 2026)
        XCTAssertEqual(comps.month, 12)
        XCTAssertEqual(comps.day, 28)
        XCTAssertEqual(comps.hour, 18)
        XCTAssertEqual(comps.minute, 30)
        XCTAssertEqual(draft.reminderLeadMinutes, 15)
        XCTAssertTrue(draft.title.contains("Rechnung"))
    }
}
