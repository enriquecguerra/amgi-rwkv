import AnkiClients
import AnkiKit
import Dependencies
import Testing
@testable import DecksFeature

@Suite @MainActor
struct StudyLandingQueueCountTests {
    @Test func dueNowUsesTheQueueInsteadOfTheDeckList() async {
        let treeCounts = DeckCounts(newCount: 415, learnCount: 0, reviewCount: 0)
        let id = DeckID(1)
        await withDependencies {
            $0.deckClient.fetchTree = {
                [DeckTreeNode(id: id, name: "Medicine", fullName: "Medicine",
                              counts: treeCounts, isFiltered: false, children: [])]
            }
            $0.deckClient.fetchStudyTree = {
                [DeckTreeNode(id: id, name: "Medicine", fullName: "Medicine",
                              counts: .zero, isFiltered: false, children: [])]
            }
            $0.statsClient = StatsClient.graphsOnly { _, _ in GraphsSnapshot() }
        } operation: {
            let model = StudyLandingModel()
            await model.load()

            guard case .loaded(let summary, let decks) = model.contentState else {
                Issue.record("An empty queue should produce a loaded Today screen")
                return
            }
            #expect(summary.totalDue == 0)
            #expect(summary.deckCount == 0)
            #expect(decks.isEmpty)
        }
    }
}
