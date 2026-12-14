import SwiftUI

struct DictionaryAttributionView: View {
    @Environment(\.locale) private var locale

    var body: some View {
        List {
            Section("dictionary.details.section") {
                LabeledContent("dictionary.details.name") {
                    Text(verbatim: "FreeDict English-Chinese")
                }
                LabeledContent("dictionary.details.edition") {
                    Text(verbatim: "2025.11.23")
                }
                LabeledContent("dictionary.details.headwords") {
                    Text(24_772, format: .number)
                }
            }

            Section("dictionary.source.section") {
                Text("dictionary.source.description")
                if let sourceURL = URL(
                    string: "https://download.freedict.org/dictionaries/eng-zho/"
                ) {
                    Link(
                        AppLocalization.string(
                            "dictionary.source.website",
                            locale: locale
                        ),
                        destination: sourceURL
                    )
                }
                if let licenseURL = URL(
                    string: "https://creativecommons.org/licenses/by-sa/3.0/"
                ) {
                    Link(
                        AppLocalization.string(
                            "dictionary.source.license",
                            locale: locale
                        ),
                        destination: licenseURL
                    )
                }
            }

            Section("dictionary.changes.section") {
                Text("dictionary.changes.description")
            }

            Section {
                NavigationLink("dictionary.license.full") {
                    DictionaryLicenseView()
                }
            }
        }
        .navigationTitle("dictionary.title")
    }
}
