#if Foundation
    public import Foundation
    import Locale_Dependency

    extension DependencyValues {

        public var locale: Foundation.Locale {
            get { self[LocaleKey.self] }
            set {
                self[LocaleKey.self] = newValue
                if !DependencyValues.isPreparing, let locale = Locale::Locale(newValue) {
                    storage.locale = locale
                }
            }
        }

        public var preferredLocales: [Foundation.Locale] {
            get { self[PreferredLocalesKey.self] }
            set {
                self[PreferredLocalesKey.self] = newValue
                if !DependencyValues.isPreparing {
                    storage.preferredLocales = newValue.compactMap { Locale::Locale($0) }
                }
            }
        }

        fileprivate enum LocaleKey: DependencyKey {}

        fileprivate enum PreferredLocalesKey: DependencyKey {}
    }

    extension DependencyValues.LocaleKey {
        static var liveValue: Foundation.Locale { Foundation.Locale(Lowered.value(.live) { $0.locale }) }

        static var previewValue: Foundation.Locale { Foundation.Locale(Lowered.value(.preview) { $0.locale }) }

        static var testValue: Foundation.Locale { Foundation.Locale(Lowered.value(.test) { $0.locale }) }
    }

    extension DependencyValues.PreferredLocalesKey {
        static var liveValue: [Foundation.Locale] {
            Lowered.value(.live) { $0.preferredLocales }.map { Foundation.Locale($0) }
        }

        static var previewValue: [Foundation.Locale] {
            Lowered.value(.preview) { $0.preferredLocales }.map { Foundation.Locale($0) }
        }

        static var testValue: [Foundation.Locale] {
            Lowered.value(.test) { $0.preferredLocales }.map { Foundation.Locale($0) }
        }
    }

    extension Foundation.Locale {
        fileprivate init(_ locale: Locale::Locale) {
            self.init(identifier: locale.description)
        }
    }

    extension Locale::Locale {
        fileprivate init?(_ locale: Foundation.Locale) {
            for identifier in [locale.identifier(.bcp47), Self.simplified(locale)] {
                guard let identifier else { continue }
                do {
                    self = try Locale::Locale(IETF.BCP.`47`.Tag(identifier))
                    return
                } catch {
                    continue
                }
            }
            return nil
        }

        private static func simplified(_ locale: Foundation.Locale) -> String? {
            guard let language = locale.language.languageCode?.identifier else { return nil }
            var parts = [language]
            if let script = locale.language.script?.identifier { parts.append(script) }
            if let region = locale.region?.identifier { parts.append(region) }
            return parts.joined(separator: "-")
        }
    }
#endif
