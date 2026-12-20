import Foundation

/// The small amount of attribution state kept on the device.
struct AttributionStore {
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var state: InstallAttributionState? {
        get {
            defaults.data(forKey: AppStorageKeys.installAttributionState)
                .flatMap { try? JSONDecoder().decode(InstallAttributionState.self, from: $0) }
        }
        nonmutating set {
            defaults.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: AppStorageKeys.installAttributionState)
        }
    }

    var heardAbout: HeardAbout? {
        defaults.string(forKey: AppStorageKeys.heardAbout).flatMap(HeardAbout.init(rawValue:))
    }

    var reportedMilestones: [PurchaseMilestone] {
        (defaults.stringArray(forKey: AppStorageKeys.reportedPurchaseMilestones) ?? []).compactMap(PurchaseMilestone.init(rawValue:))
    }

    func markReported(_ milestone: PurchaseMilestone) {
        guard !reportedMilestones.contains(milestone) else { return }
        defaults.set((reportedMilestones + [milestone]).map(\.rawValue), forKey: AppStorageKeys.reportedPurchaseMilestones)
    }
}
