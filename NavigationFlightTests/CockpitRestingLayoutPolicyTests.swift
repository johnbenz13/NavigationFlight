import CoreGraphics
import Testing
@testable import NavigationFlight

@Suite("Cockpit resting layout policy")
struct CockpitRestingLayoutPolicyTests {
    @Test("iPad portrait uses a fixed lower console and gives the map the remaining height")
    func iPadPortraitUsesFixedLowerConsole() {
        let layout = CockpitRestingLayoutPolicy.layout(
            for: .init(width: 834, height: 1_146, horizontalSizeClass: .regular)
        )

        #expect(layout.composition == .lowerConsole)
        #expect(layout.consoleExtent == 264)
        #expect(layout.mapExtent == 882)

        let amendment = CockpitRestingLayoutPolicy.layout(for: .init(
            width: 834, height: 1_146, horizontalSizeClass: .regular, isAmending: true
        ))
        #expect(amendment.consoleExtent == 288)
        #expect(amendment.mapExtent == 858)

        let regularPhone = CockpitRestingLayoutPolicy.layout(for: .init(
            width: 834, height: 1_146, horizontalSizeClass: .regular, isPhone: true
        ))
        #expect(regularPhone.consoleExtent == 288)
    }

    @Test("iPad landscape uses the approved map and fixed side rail hierarchy")
    func iPadLandscapeUsesFixedSideRail() {
        let layout = CockpitRestingLayoutPolicy.layout(
            for: .init(width: 1_210, height: 802, horizontalSizeClass: .regular)
        )

        #expect(layout.composition == .sideRail)
        #expect(layout.consoleExtent == 370)
        #expect(layout.mapExtent == 840)
    }

    @Test("iPhone portrait keeps approximately two thirds of usable height for the map")
    func iPhonePortraitKeepsMapPrimary() {
        let layout = CockpitRestingLayoutPolicy.layout(
            for: .init(width: 402, height: 826, horizontalSizeClass: .compact, isPhone: true)
        )

        #expect(layout.composition == .lowerConsole)
        #expect(layout.consoleExtent == 268)
        #expect(layout.mapExtent == 558)
        #expect(layout.mapExtent / 826 > 0.66)
    }
    @Test("Phone collapse releases 196pt without changing iPad or amendment layout")
    func collapseRespectsDeviceAndWorkspace() {
        for isPhone in [false, true] {
            for isAmending in [false, true] {
                let layout = CockpitRestingLayoutPolicy.layout(for: .init(
                    width: 402, height: 717, horizontalSizeClass: .compact,
                    isPhone: isPhone, phoneConsoleCollapsed: true, isAmending: isAmending
                ))
                #expect(layout.consoleExtent == (isPhone && !isAmending ? 72 : 278))
                #expect(layout.mapExtent + layout.consoleExtent == 717)
            }
        }
        for size in [CGSize(width: 834, height: 1146), CGSize(width: 1210, height: 802)] {
            let expanded = CockpitRestingLayoutPolicy.layout(for: .init(
                width: size.width, height: size.height, horizontalSizeClass: .regular))
            let collapsed = CockpitRestingLayoutPolicy.layout(for: .init(
                width: size.width, height: size.height, horizontalSizeClass: .regular, phoneConsoleCollapsed: true))
            #expect(expanded == collapsed)
        }
        let short = CockpitRestingLayoutPolicy.layout(for: .init(
            width: 402, height: 40, horizontalSizeClass: .compact, isPhone: true, phoneConsoleCollapsed: true))
        #expect(short.consoleExtent == 40)
        #expect(short.mapExtent == 0)
    }

}
