import Testing
@testable import ThalmeshAppUI

@Suite struct PermissionPlaceTests {
    @Test func plainWordsBeforeThePlaceAreAPrefix() {
        let place = PermissionPlace("Outside its folders: ~/shared/logs")
        #expect(place.prefix == "Outside its folders:")
        #expect(place.value == "~/shared/logs")
    }

    @Test func aPathWithAColonStaysWhole() {
        let place = PermissionPlace("~/notes: draft.md")
        #expect(place.prefix.isEmpty)
        #expect(place.value == "~/notes: draft.md")
    }

    @Test func aPlaceWithoutPrefixStaysWhole() {
        let place = PermissionPlace("/tmp/build")
        #expect(place.prefix.isEmpty)
        #expect(place.value == "/tmp/build")
    }
}
