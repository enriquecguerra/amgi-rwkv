import AnkiClients
import AnkiKit
import AppShared
import Dependencies
import Testing
@testable import DecksFeature

@MainActor
@Suite struct DeckDetailCountTests {
    @Test func parentAndChildrenUseTheSameDeckTree() async {
        let child = DeckTreeNode(
            id: DeckID(2), name: "Branches", fullName: "Trees::Branches",
            counts: DeckCounts(newCount: 3, learnCount: 0, reviewCount: 0),
            isFiltered: false, children: []
        )
        let parent = DeckTreeNode(
            id: DeckID(1), name: "Trees", fullName: "Trees",
            counts: DeckCounts(newCount: 7, learnCount: 0, reviewCount: 0),
            isFiltered: false, children: [child]
        )
        await withDependencies {
            $0.deckClient.fetchTree = { [parent] }
            $0.deckClient.countsForDeck = { _ in DeckCounts(newCount: 7, learnCount: 0, reviewCount: 10) }
        } operation: {
            let store = CollectionStore()
            await withDependencies {
                $0.collectionStore = store
            } operation: {
                let model = DeckDetailModel(deck: DeckInfo(
                    id: parent.id, name: parent.fullName, counts: .zero, isFiltered: false
                ))
                await model.loadDeckTree()

                #expect(model.counts.total == 7)
                #expect(model.childDecks.first?.counts.total == 3)
            }
        }
    }
}
