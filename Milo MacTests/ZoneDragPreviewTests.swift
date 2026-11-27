import Testing
import Foundation
@testable import Milo

/// The members of a dragged zone follow the finger from `MiloStore.zoneDragPreview`
/// instead of stepping behind the WebSocket echoes. When the preview stops matching what
/// the backend does to each room (`VolumeService._move`: the same delta, each room held at
/// the limits), a member's thumb snaps to another level at the end of the drag.
///
/// No connection: the limits are the fallback ones, `VolumeDefaults`.
@MainActor
struct ZoneDragPreviewTests {

    @Test("Every member moves by the drag's delta from its own level")
    func membersMoveByTheDelta() {
        let store = MiloStore()
        let members = [(mac: "aa", liveDb: -40.0), (mac: "bb", liveDb: -50.0)]

        store.previewZoneDrag(members: members, deltaDb: 2)
        store.previewZoneDrag(members: members, deltaDb: 3)

        #expect(store.zoneDragPreview["aa"] == -35)
        #expect(store.zoneDragPreview["bb"] == -45)
    }

    @Test("A member stops at the limit and comes back down from it, as the backend moves it")
    func aMemberIsHeldAtTheLimit() {
        let store = MiloStore()
        let top = VolumeDefaults.limitMaxDb
        let members = [(mac: "near", liveDb: top - 2), (mac: "far", liveDb: top - 20)]

        store.previewZoneDrag(members: members, deltaDb: 5)
        #expect(store.zoneDragPreview["near"] == top)
        #expect(store.zoneDragPreview["far"] == top - 15)

        store.previewZoneDrag(members: members, deltaDb: -5)
        #expect(store.zoneDragPreview["near"] == top - 5)
        #expect(store.zoneDragPreview["far"] == top - 20)
    }

    @Test("The live levels take over again after the release")
    func thePreviewEndsAfterTheRelease() async throws {
        let store = MiloStore()
        store.previewZoneDrag(members: [(mac: "aa", liveDb: -40)], deltaDb: 1)

        store.endZoneDragPreview()
        #expect(store.zoneDragPreview["aa"] == -39, "held until the last echo is in")

        try await Task.sleep(nanoseconds: 900_000_000)
        #expect(store.zoneDragPreview.isEmpty)
    }

    @Test("A drag started during the hold keeps its preview")
    func aNewDragKeepsItsPreview() async throws {
        let store = MiloStore()
        store.previewZoneDrag(members: [(mac: "aa", liveDb: -40)], deltaDb: 1)
        store.endZoneDragPreview()

        store.previewZoneDrag(members: [(mac: "aa", liveDb: -40)], deltaDb: 1)
        try await Task.sleep(nanoseconds: 900_000_000)

        #expect(store.zoneDragPreview["aa"] == -38)
    }
}
