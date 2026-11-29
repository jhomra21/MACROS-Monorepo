import SwiftUI

/// The ring colors the Today rings use: the user's custom colors with Pro, the standard ones otherwise.
struct StreakPaletteReader<Content: View>: View {
    @Environment(AppEntitlements.self) private var entitlements
    @AppStorage(AppStorageKeys.customProteinRingColor, store: .macroRingColors) private var proteinHex =
        MacroRingColorStorage.defaultProteinHex
    @AppStorage(AppStorageKeys.customCarbRingColor, store: .macroRingColors) private var carbHex =
        MacroRingColorStorage.defaultCarbHex
    @AppStorage(AppStorageKeys.customFatRingColor, store: .macroRingColors) private var fatHex =
        MacroRingColorStorage.defaultFatHex
    @ViewBuilder let content: (MacroRingPalette) -> Content

    var body: some View {
        content(palette)
    }

    private var palette: MacroRingPalette {
        guard entitlements.canUse(.customMacroRingColors) else { return .standard }
        return MacroRingColorStorage(proteinHex: proteinHex, carbHex: carbHex, fatHex: fatHex).customPalette ?? .standard
    }
}
