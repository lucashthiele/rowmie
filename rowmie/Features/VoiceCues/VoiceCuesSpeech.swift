import Foundation

/// What the voice says and the voice that says it, always in the same language.
enum VoiceCuesSpeech {
    struct Sample: Equatable {
        let text: String
        /// Language of the system voice.
        let voice: String
    }

    static func sample(language: String = RWLocale.appLanguage) -> Sample {
        let portuguese = language.hasPrefix("pt")
        let bundle = RWLocale.bundle(for: portuguese ? "pt-BR" : "en") ?? .main
        return Sample(
            text: String(localized: "Next Block: four minutes at a Target of two oh five per five hundred.", bundle: bundle),
            voice: portuguese ? "pt-BR" : "en-US")
    }
}
