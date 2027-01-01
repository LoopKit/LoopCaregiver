//
//  AppExpirationTests.swift
//  LoopCaregiverTests
//

@testable import LoopCaregiver
import XCTest

final class AppExpirationTests: XCTestCase {
    private let buildDate = Date(timeIntervalSince1970: 1_800_000_000)
    private let profileExpiration = Date(timeIntervalSince1970: 1_830_000_000)

    func testExpiration_WhenTestFlight_Is90DaysAfterBuildWithoutProfile() {
        // Act
        let expiration = AppExpirationAlerter.calculateExpirationDate(
            isTestFlight: true,
            buildDate: buildDate,
            profileExpiration: nil
        )

        // Assert
        XCTAssertEqual(expiration, buildDate.addingTimeInterval(90 * 24 * 60 * 60))
    }

    func testExpiration_WhenTestFlightWithoutBuildDate_IsUnknown() {
        // Act
        let expiration = AppExpirationAlerter.calculateExpirationDate(
            isTestFlight: true,
            buildDate: nil,
            profileExpiration: profileExpiration
        )

        // Assert
        XCTAssertNil(expiration)
    }

    func testExpiration_WhenNotTestFlight_IsProfileExpiration() {
        // Act
        let expiration = AppExpirationAlerter.calculateExpirationDate(
            isTestFlight: false,
            buildDate: buildDate,
            profileExpiration: profileExpiration
        )

        // Assert
        XCTAssertEqual(expiration, profileExpiration)
    }

    func testProfileExpiration_WhenProfileHasBytesThatAreNotText_IsFound() {
        // Arrange
        var profile = Data([0x30, 0x82, 0xFF, 0x0D, 0x0A, 0x80])
        profile.append(Data("<key>ExpirationDate</key>\n\t<date>2027-12-31T11:59:03Z</date>".utf8))
        profile.append(Data([0xC3, 0x28, 0xFE]))

        // Act
        let expiration = BuildDetails.profileExpirationDate(from: profile)

        // Assert
        XCTAssertEqual(expiration, ISO8601DateFormatter().date(from: "2027-12-31T11:59:03Z"))
    }

    func testBuildDate_WhenAppIsBuilt_IsSavedAsDate() {
        XCTAssertNotNil(BuildDetails.default.buildDate)
    }
}
