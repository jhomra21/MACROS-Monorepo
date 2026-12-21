import Foundation

nonisolated enum AddFoodEntryPoint: String, Hashable, Identifiable, Sendable {
    case addFood = "add-food"
    case scanBarcode = "scan-barcode"
    case scanLabel = "scan-label"
    case manualEntry = "manual-entry"

    var id: String { rawValue }
}

nonisolated enum AppOpenRequest: Hashable, Sendable {
    case addFood(AddFoodEntryPoint)
    case sharing(inviteInput: String?)
    case sharingPerson(profileId: String)
    case today
    case logAgain
    case weeklyRecap

    /// The `openRequest` value a local notification carries.
    init?(notificationValue: String?) {
        switch notificationValue {
        case "add-food": self = .addFood(.addFood)
        case "weekly-recap": self = .weeklyRecap
        default: return nil
        }
    }

    init?(url: URL) {
        guard
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
            components.scheme == SharedAppConfiguration.deepLinkScheme
        else {
            return nil
        }

        switch components.host {
        case "add-food":
            let path = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            let entryPoint = path.isEmpty ? .addFood : AddFoodEntryPoint(rawValue: path)
            guard let entryPoint else { return nil }
            self = .addFood(entryPoint)
        case "sharing":
            let pathComponents = components.path.split(separator: "/").map(String.init)
            if pathComponents.count == 2, pathComponents.first == "person",
                let profileId = pathComponents.last
            {
                self = .sharingPerson(profileId: profileId)
            } else if pathComponents.first == "invite", let token = pathComponents.dropFirst().first {
                self = .sharing(inviteInput: token)
            } else {
                self = .sharing(inviteInput: nil)
            }
        case "today":
            self = .today
        case "log-again":
            self = .logAgain
        case "weekly-recap":
            self = .weeklyRecap
        default:
            return nil
        }
    }

    var url: URL {
        switch self {
        case let .addFood(entryPoint):
            if entryPoint == .addFood {
                return URL(string: "\(SharedAppConfiguration.deepLinkScheme)://add-food")!
            }

            return URL(string: "\(SharedAppConfiguration.deepLinkScheme)://add-food/\(entryPoint.rawValue)")!
        case let .sharing(inviteInput):
            if let inviteInput {
                return URL(string: "\(SharedAppConfiguration.deepLinkScheme)://sharing/invite/\(inviteInput)")!
            }
            return URL(string: "\(SharedAppConfiguration.deepLinkScheme)://sharing")!
        case let .sharingPerson(profileId):
            return URL(string: "\(SharedAppConfiguration.deepLinkScheme)://sharing")!
                .appendingPathComponent("person")
                .appendingPathComponent(profileId)
        case .today:
            return URL(string: "\(SharedAppConfiguration.deepLinkScheme)://today")!
        case .logAgain:
            return URL(string: "\(SharedAppConfiguration.deepLinkScheme)://log-again")!
        case .weeklyRecap:
            return URL(string: "\(SharedAppConfiguration.deepLinkScheme)://weekly-recap")!
        }
    }
}
