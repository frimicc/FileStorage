import Foundation
import Dependencies

public protocol FileStorage: Sendable {
    func load(_ url: URL) throws -> Data
    func save(_ data: Data, _ url: URL) async throws -> Void
}

public struct FileStorageMock: FileStorage {
    public var loadClosure: (@Sendable (_ url: URL) throws -> Data)?
    public func load(_ url: URL) throws -> Data {
        guard let loadClosure else { fatalError("loadClosure is unimplemented") }
        return try loadClosure(url)
    }

    public var saveClosure: (@Sendable (_ data: Data, _ url: URL) async throws -> Void)?
    public func save(_ data: Data, _ url: URL) async throws {
        guard let saveClosure else { fatalError("saveClosure is unimplemented") }
        return try await saveClosure(data, url)
    }
}

func getMock() -> FileStorage {
    let mock = FileStorageMock()
    return mock
}

public struct FileStorageKey: TestDependencyKey {
    public static let testValue: FileStorage = getMock()
}

public extension DependencyValues {
    var fileStorage: FileStorage {
        get { self[FileStorageKey.self] }
        set { self[FileStorageKey.self] = newValue }
    }
}
