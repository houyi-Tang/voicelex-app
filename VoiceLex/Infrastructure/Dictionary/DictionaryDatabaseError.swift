import Foundation

enum DictionaryDatabaseError: Error, Equatable, Sendable {
    case resourceMissing
    case cannotOpen(Int32)
    case corrupt
    case unsupportedSchema(expected: Int, actual: Int)
    case queryFailed(Int32)

    var appError: AppError {
        switch self {
        case .resourceMissing:
            .dictionaryResourceMissing
        case .unsupportedSchema:
            .dictionarySchemaUnsupported
        case .cannotOpen, .corrupt:
            .dictionaryDatabaseInvalid
        case .queryFailed:
            .dictionaryQueryFailed
        }
    }
}
