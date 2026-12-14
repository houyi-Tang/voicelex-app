import Foundation
import SQLite3

nonisolated final class SQLiteDictionaryConnection {
    enum Binding {
        case integer(Int64)
        case text(String)
    }

    private static let transientDestructor = unsafeBitCast(
        -1,
        to: sqlite3_destructor_type.self
    )

    private var database: OpaquePointer?

    init(readOnlyURL: URL) throws {
        var openedDatabase: OpaquePointer?
        let flags = SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX
        let result = sqlite3_open_v2(readOnlyURL.path, &openedDatabase, flags, nil)
        guard result == SQLITE_OK, let openedDatabase else {
            if let openedDatabase {
                sqlite3_close_v2(openedDatabase)
            }
            throw DictionaryDatabaseError.cannotOpen(result)
        }

        database = openedDatabase
        sqlite3_extended_result_codes(openedDatabase, 1)
        try execute("PRAGMA query_only = ON")
        try execute("PRAGMA case_sensitive_like = ON")
    }

    deinit {
        if let database {
            sqlite3_close_v2(database)
        }
    }

    func execute(_ sql: String) throws {
        guard let database else {
            throw DictionaryDatabaseError.cannotOpen(SQLITE_MISUSE)
        }
        let result = sqlite3_exec(database, sql, nil, nil, nil)
        guard result == SQLITE_OK else {
            throw mappedError(code: result)
        }
    }

    func rows(
        _ sql: String,
        bindings: [Binding] = [],
        consume: (OpaquePointer) throws -> Void
    ) throws {
        guard let database else {
            throw DictionaryDatabaseError.cannotOpen(SQLITE_MISUSE)
        }

        var statement: OpaquePointer?
        let prepareResult = sqlite3_prepare_v2(database, sql, -1, &statement, nil)
        guard prepareResult == SQLITE_OK, let statement else {
            throw mappedError(code: prepareResult)
        }
        defer { sqlite3_finalize(statement) }

        for (offset, binding) in bindings.enumerated() {
            let index = Int32(offset + 1)
            let bindResult: Int32
            switch binding {
            case .integer(let value):
                bindResult = sqlite3_bind_int64(statement, index, value)
            case .text(let value):
                bindResult = sqlite3_bind_text(
                    statement,
                    index,
                    value,
                    -1,
                    Self.transientDestructor
                )
            }
            guard bindResult == SQLITE_OK else {
                throw mappedError(code: bindResult)
            }
        }

        while true {
            let stepResult = sqlite3_step(statement)
            switch stepResult {
            case SQLITE_ROW:
                try consume(statement)
            case SQLITE_DONE:
                return
            default:
                throw mappedError(code: stepResult)
            }
        }
    }

    func text(_ statement: OpaquePointer, column: Int32) -> String {
        guard let value = sqlite3_column_text(statement, column) else {
            return ""
        }
        return String(cString: value)
    }

    func integer(_ statement: OpaquePointer, column: Int32) -> Int64 {
        sqlite3_column_int64(statement, column)
    }

    func optionalInteger(
        _ statement: OpaquePointer,
        column: Int32
    ) -> Int64? {
        guard sqlite3_column_type(statement, column) != SQLITE_NULL else {
            return nil
        }
        return integer(statement, column: column)
    }

    private func mappedError(code: Int32) -> DictionaryDatabaseError {
        let primaryCode = code & 0xFF
        if primaryCode == SQLITE_CORRUPT || primaryCode == SQLITE_NOTADB {
            return .corrupt
        }
        return .queryFailed(code)
    }
}
