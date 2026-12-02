import XCTest
@testable import VaultTrackerCore

final class ReminderTimeTests: XCTestCase {
    func testWindowStartIsParsed() {
        XCTAssertEqual(ReminderTime.windowStart("14:00 - 16:00"), ReminderTime(hour: 14, minute: 0))
        XCTAssertEqual(ReminderTime.windowStart("9:30–11:00"), ReminderTime(hour: 9, minute: 30))
    }

    func testReminderIsFifteenMinutesBeforeTheWindow() {
        let time = ReminderTime.reminder(forWindow: "14:00 - 16:00")
        XCTAssertEqual(time, ReminderTime(hour: 13, minute: 45))
        XCTAssertEqual(time?.label, "13:45")
        XCTAssertEqual(ReminderTime.reminder(forWindow: "09:10 - 10:00"), ReminderTime(hour: 8, minute: 55))
    }

    func testReminderWrapsOverMidnight() {
        XCTAssertEqual(ReminderTime.reminder(forWindow: "00:10 - 02:00"), ReminderTime(hour: 23, minute: 55))
    }

    func testInvalidWindowsHaveNoReminder() {
        XCTAssertNil(ReminderTime.reminder(forWindow: ""))
        XCTAssertNil(ReminderTime.reminder(forWindow: "after dark"))
        XCTAssertNil(ReminderTime.reminder(forWindow: "25:00 - 26:00"))
        XCTAssertNil(ReminderTime.reminder(forWindow: "14:75 - 16:00"))
    }

    func testVaultReminderWindowComesFromTheFirstStepThatHasOne() {
        let catalog = makeCatalogWithWindow()
        XCTAssertEqual(catalog.vaults[0].reminderWindow, "14:00 - 16:00")
        XCTAssertNil(catalog.vaults[1].reminderWindow)
    }
}
