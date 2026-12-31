//
//  BuildDetails.swift
//  Loop
//
//  Created by Pete Schwamb on 6/13/23.
//

import Foundation

class BuildDetails {
    static var `default` = BuildDetails()

    let dict: [String: Any]
    private var cachedProfileExpirationDate: Date?

    init() {
        guard let url = Bundle.main.url(forResource: "BuildDetails", withExtension: ".plist"),
           let data = try? Data(contentsOf: url),
           let parsed = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else {
            dict = [:]
            return
        }
        dict = parsed
        cachedProfileExpirationDate = loadProfileExpirationDate()
    }

    var buildDate: Date? {
        return dict["com-app-build-date"] as? Date
    }

    var xcodeVersion: String? {
        return dict["com-app-xcode-version"] as? String
    }

    var gitRevision: String? {
        return dict["com-app-git-revision"] as? String
    }

    var gitBranch: String? {
        return dict["com-app-git-branch"] as? String
    }

    var sourceRoot: String? {
        return dict["com-app-srcroot"] as? String
    }

    var profileExpiration: Date? {
        return cachedProfileExpirationDate
    }

    var profileExpirationString: String {
        if let profileExpiration = cachedProfileExpirationDate {
            return "\(profileExpiration)"
        } else {
            return "N/A"
        }
    }

    // These strings are only configured if it is a workspace build
    var workspaceGitRevision: String? {
        return dict["com-app-workspace-git-revision"] as? String
    }

    var workspaceGitBranch: String? {
       return dict["com-app-workspace-git-branch"] as? String
   }
    
    private func loadProfileExpirationDate() -> Date? {
        guard
            let profilePath = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision"),
            let profileData = try? Data(contentsOf: URL(fileURLWithPath: profilePath))
        else {
            print(
                "WARNING: Could not find or read `embedded.mobileprovision`. If running on Simulator, there are no provisioning profiles."
            )
            return nil
        }

        return Self.profileExpirationDate(from: profileData)
    }

    static func profileExpirationDate(from profileData: Data) -> Date? {
        // A profile is signed, so part of it is not text. Unlike ASCII, Latin-1 accepts every byte.
        guard let profile = String(data: profileData, encoding: .isoLatin1) else {
            return nil
        }

        let regexPattern = "<key>ExpirationDate</key>[\\W]*?<date>(.*?)</date>"
        guard let regex = try? NSRegularExpression(pattern: regexPattern, options: []),
              let match = regex.firstMatch(
                in: profile,
                options: [],
                range: NSRange(profile.startIndex..., in: profile)
              ),
              let range = Range(match.range(at: 1), in: profile)
        else {
            print("Warning: Could not create regex or find match.")
            return nil
        }

        let dateString = String(profile[range])
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.timeZone = TimeZone(secondsFromGMT: 0)

        return dateFormatter.date(from: dateString)
    }
}
