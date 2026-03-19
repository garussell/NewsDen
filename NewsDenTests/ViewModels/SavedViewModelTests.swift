import Testing
import Foundation
@testable import NewsDen

@Suite("SavedViewModel")
@MainActor
struct SavedViewModelTests {

    private func makeDefaults() -> UserDefaults {
        let suiteName = "test.saved.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    // MARK: - Initial State

    @Test("Starts empty with no saved data")
    func initialStateEmpty() {
        let vm = SavedViewModel(defaults: makeDefaults())
        #expect(vm.savedArticles.isEmpty)
        #expect(vm.savedCount == 0)
    }

    // MARK: - Bookmark Toggle

    @Test("Toggling bookmark adds article")
    func bookmarkAdds() {
        let vm = SavedViewModel(defaults: makeDefaults())
        let article = TestFixtures.makeArticle(url: "https://example.com/1")

        vm.toggleBookmark(article)

        #expect(vm.savedArticles.count == 1)
        #expect(vm.isBookmarked(article))
    }

    @Test("Toggling bookmark removes previously saved article")
    func bookmarkRemoves() {
        let vm = SavedViewModel(defaults: makeDefaults())
        let article = TestFixtures.makeArticle(url: "https://example.com/1")

        vm.toggleBookmark(article)
        vm.toggleBookmark(article)

        #expect(vm.savedArticles.isEmpty)
        #expect(!vm.isBookmarked(article))
    }

    @Test("Bookmark matching is by URL, not by ID")
    func bookmarkMatchesByURL() {
        let vm = SavedViewModel(defaults: makeDefaults())
        let article1 = TestFixtures.makeArticle(id: UUID(), url: "https://example.com/same")
        let article2 = TestFixtures.makeArticle(id: UUID(), url: "https://example.com/same")

        vm.toggleBookmark(article1)
        #expect(vm.isBookmarked(article2), "Same URL should be considered bookmarked")
    }

    @Test("New bookmark is inserted at front")
    func bookmarkInsertedAtFront() {
        let vm = SavedViewModel(defaults: makeDefaults())
        let first = TestFixtures.makeArticle(url: "https://example.com/first")
        let second = TestFixtures.makeArticle(url: "https://example.com/second")

        vm.toggleBookmark(first)
        vm.toggleBookmark(second)

        #expect(vm.savedArticles[0].url == "https://example.com/second")
        #expect(vm.savedArticles[1].url == "https://example.com/first")
    }

    // MARK: - Remove at Offsets

    @Test("Removes article at specified offset")
    func removeAtOffsets() {
        let vm = SavedViewModel(defaults: makeDefaults())
        let a = TestFixtures.makeArticle(url: "https://example.com/a")
        let b = TestFixtures.makeArticle(url: "https://example.com/b")

        vm.toggleBookmark(a)
        vm.toggleBookmark(b)
        vm.removeArticle(at: IndexSet(integer: 0))

        #expect(vm.savedArticles.count == 1)
        #expect(vm.savedArticles[0].url == "https://example.com/a")
    }

    // MARK: - savedCount

    @Test("savedCount reflects current count")
    func savedCountAccurate() {
        let vm = SavedViewModel(defaults: makeDefaults())
        #expect(vm.savedCount == 0)

        vm.toggleBookmark(TestFixtures.makeArticle(url: "https://example.com/1"))
        #expect(vm.savedCount == 1)

        vm.toggleBookmark(TestFixtures.makeArticle(url: "https://example.com/2"))
        #expect(vm.savedCount == 2)
    }

    // MARK: - Persistence

    @Test("Saved articles persist across ViewModel instances")
    func persistenceRoundTrip() {
        let defaults = makeDefaults()

        let vm1 = SavedViewModel(defaults: defaults)
        vm1.toggleBookmark(TestFixtures.makeArticle(
            title: "Persisted Article",
            url: "https://example.com/persisted"
        ))

        let vm2 = SavedViewModel(defaults: defaults)
        #expect(vm2.savedArticles.count == 1)
        #expect(vm2.savedArticles[0].title == "Persisted Article")
    }

    @Test("Removing and re-creating ViewModel reflects removal")
    func removalPersists() {
        let defaults = makeDefaults()
        let article = TestFixtures.makeArticle(url: "https://example.com/remove-me")

        let vm1 = SavedViewModel(defaults: defaults)
        vm1.toggleBookmark(article)
        vm1.toggleBookmark(article)

        let vm2 = SavedViewModel(defaults: defaults)
        #expect(vm2.savedArticles.isEmpty)
    }

    @Test("Corrupted UserDefaults data results in empty state")
    func corruptedDataFallback() {
        let defaults = makeDefaults()
        defaults.set("not valid json".data(using: .utf8), forKey: "savedArticles")

        let vm = SavedViewModel(defaults: defaults)
        #expect(vm.savedArticles.isEmpty)
    }
}
