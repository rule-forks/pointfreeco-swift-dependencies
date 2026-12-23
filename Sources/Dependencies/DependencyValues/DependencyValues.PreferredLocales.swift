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
            get { self[PreferredLocalesKey.self].preferredLocales }
            set {
                self[PreferredLocalesKey.self] = PreferredLocales(constantLocales: newValue)
                if !DependencyValues.isPreparing {
                    storage.preferredLocales = newValue.compactMap { Locale::Locale($0) }
                }
            }
        }

        fileprivate enum LocaleKey: DependencyKey {}

        fileprivate enum PreferredLocalesKey: DependencyKey {}
    }

    extension DependencyValues.LocaleKey {
        static var liveValue: Foundation.Locale { .autoupdatingCurrent }
    }

    extension DependencyValues.PreferredLocalesKey {
        static var liveValue: DependencyValues.PreferredLocales { DependencyValues.PreferredLocales() }
    }

    extension DependencyValues {
        fileprivate struct PreferredLocales: Sendable {
            var constantLocales: [Foundation.Locale]?
        }
    }

    extension DependencyValues.PreferredLocales {
        fileprivate var preferredLocales: [Foundation.Locale] {
            constantLocales ?? Foundation.Locale.preferredLanguages.map { Foundation.Locale(identifier: $0) }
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
