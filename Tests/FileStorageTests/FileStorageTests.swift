import Foundation
import Testing
import Dependencies
import DependenciesTestSupport
@testable import FileStorage

private struct TestError: Error {}

@Suite(.dependencies)
struct FileStorageTests {
  private let url = URL(fileURLWithPath: "/tmp/file-storage-test.dat")

  @Test(.dependency(\.fileStorage, FileStorageMock(loadClosure: { _ in Data("hello".utf8) })))
  func loadReturnsDataFromClosure() throws {
    @Dependency(\.fileStorage) var fileStorage
    let data = try fileStorage.load(url)
    #expect(data == Data("hello".utf8))
  }

  @Test(.dependency(\.fileStorage, FileStorageMock(loadClosure: { _ in throw TestError() })))
  func loadPropagatesError() {
    @Dependency(\.fileStorage) var fileStorage
    #expect(throws: TestError.self) {
      _ = try fileStorage.load(url)
    }
  }

  @Test(.dependency(\.fileStorage, FileStorageMock(saveClosure: { _, _ in })))
  func saveAcceptsDataWithoutError() async throws {
    @Dependency(\.fileStorage) var fileStorage
    try await fileStorage.save(Data("hello".utf8), url)
  }

  @Test(.dependency(\.fileStorage, FileStorageMock(saveClosure: { _, _ in throw TestError() })))
  func savePropagatesError() async {
    @Dependency(\.fileStorage) var fileStorage
    await #expect(throws: TestError.self) {
      try await fileStorage.save(Data("hello".utf8), url)
    }
  }
}