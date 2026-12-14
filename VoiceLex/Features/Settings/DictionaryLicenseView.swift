import Foundation
import SwiftUI

struct DictionaryLicenseView: View {
    private let licenseText: String

    init(bundle: Bundle = .main) {
        if let url = DictionaryResource.licenseURL(in: bundle),
           let text = try? String(contentsOf: url, encoding: .utf8) {
            licenseText = text
        } else {
            licenseText = ""
        }
    }

    var body: some View {
        ScrollView {
            Text(licenseText)
                .font(.footnote.monospaced())
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle("dictionary.license.title")
    }
}
