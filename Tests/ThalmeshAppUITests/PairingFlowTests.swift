import Testing
import ThalmeshAppCore
@testable import ThalmeshAppUI

@MainActor
@Suite struct PairingFlowTests {
    private let service = DemoPairingService()

    private func flowAtCode() async -> PairingFlow {
        let flow = PairingFlow(service: service)
        await flow.begin(scope: "home", node: "phone")
        await flow.paste(challenge: DemoPairingService.challenge)
        return flow
    }

    @Test func happyPathEndsPairedAndListed() async throws {
        let flow = PairingFlow(service: service)
        await flow.begin(scope: " home\n", node: "phone")
        #expect(flow.step == .commitment(scope: "home", text: "demo-commitment-home-phone"))
        await flow.paste(challenge: "  \(DemoPairingService.challenge)\n")
        #expect(flow.step == .code(scope: "home", request: "demo-request-home", code: DemoPairingService.code))
        await flow.paste(bundle: DemoPairingService.bundle)
        let host = PairedHostItem(scope: "home", address: "hub.example.net:443")
        #expect(flow.step == .done(host))
        #expect(flow.error == nil)
        #expect(await service.pairedHosts() == [host])
    }

    @Test func aRefusedStepStaysWithItsSentence() async {
        let flow = PairingFlow(service: service)
        await flow.begin(scope: "Home!", node: "phone")
        #expect(flow.step == .names)
        #expect(flow.error == DemoPairingError.badName.errorDescription)

        await flow.begin(scope: "home", node: "phone")
        #expect(flow.error == nil)
        await flow.paste(challenge: "nonsense")
        #expect(flow.step == .commitment(scope: "home", text: "demo-commitment-home-phone"))
        #expect(flow.error == DemoPairingError.badChallenge.errorDescription)

        await flow.paste(challenge: DemoPairingService.challenge)
        await flow.paste(bundle: "nonsense")
        #expect(flow.step == .code(scope: "home", request: "demo-request-home", code: DemoPairingService.code))
        #expect(flow.error == DemoPairingError.badBundle.errorDescription)
    }

    @Test func cancelGoesBackToTheStartAndLeavesNothingPending() async {
        let flow = await flowAtCode()
        await flow.cancel()
        #expect(flow.step == .names)
        #expect(await service.pending() == nil)
        #expect(await service.pairedHosts().isEmpty)
    }

    @Test func aNewFlowOverTheSameServiceResumesAtTheCommitment() async {
        let first = PairingFlow(service: service)
        await first.begin(scope: "home", node: "phone")
        let again = PairingFlow(service: service)
        await again.resume()
        #expect(again.step == first.step)
    }

    @Test func aNewFlowOverTheSameServiceResumesAtTheCode() async {
        let first = await flowAtCode()
        let again = PairingFlow(service: service)
        await again.resume()
        #expect(again.step == first.step)
        await again.paste(bundle: DemoPairingService.bundle)
        #expect(again.step == .done(PairedHostItem(scope: "home", address: "hub.example.net:443")))
    }

    @Test func resumeWithoutAPairingStaysAtTheStart() async {
        let flow = PairingFlow(service: service)
        await flow.resume()
        #expect(flow.step == .names)
        #expect(flow.error == nil)
    }

    @Test func stepsOutOfOrderAreIgnored() async {
        let flow = PairingFlow(service: service)
        await flow.paste(challenge: DemoPairingService.challenge)
        await flow.paste(bundle: DemoPairingService.bundle)
        #expect(flow.step == .names)
    }

    @Test func nodeIDFromTheDeviceNameAndASuffix() {
        #expect(PairingFlow.nodeID(fromDeviceName: "Robin's iPhone 17", suffix: "a1b2") == "robin-s-iphone-17-a1b2")
        #expect(PairingFlow.nodeID(fromDeviceName: "  MacBook--Pro ", suffix: "x9") == "macbook-pro-x9")
        #expect(PairingFlow.nodeID(fromDeviceName: "Ünïcode", suffix: "") == "n-code")
        let long = PairingFlow.nodeID(fromDeviceName: "Robin's MacBook Pro 16-inch 2024", suffix: "a1b2")
        #expect(long == "robin-s-macbook-pro-16-inch-a1b2")
        #expect(long.count <= 32)
        #expect(PairingFlow.nodeID(fromDeviceName: "", suffix: "a1b2") == "a1b2")
        #expect(PairingFlow.nodeID(fromDeviceName: "!!!", suffix: "") == "device")
        let suffix = PairingFlow.randomSuffix()
        #expect(suffix.count == 4)
        #expect(PairingFlow.nodeID(fromDeviceName: "iPhone", suffix: suffix) == "iphone-" + suffix)
    }

    @Test func aPairingThatIsGoneGoesBackToTheStartWithItsSentence() async {
        let flow = PairingFlow(service: ScriptedPairingService(revealError: .noPending))
        await flow.begin(scope: "home", node: "phone")
        await flow.paste(challenge: "challenge")
        #expect(flow.step == .names)
        #expect(flow.error == DemoPairingError.noPending.errorDescription)
    }

    @Test func aCancelThatFailsStaysOnTheStep() async {
        let commitment = PairingStep.commitment(scope: "home", text: "commitment")
        let flow = PairingFlow(service: ScriptedPairingService(cancelError: .noPending, pending: commitment))
        await flow.begin(scope: "home", node: "phone")
        await flow.cancel()
        #expect(flow.step == commitment)
        #expect(flow.error == DemoPairingError.noPending.errorDescription)
    }

    @Test func aSecondActionWhileTheFirstWorksIsIgnored() async {
        let service = ScriptedPairingService(startDelay: .milliseconds(100))
        let flow = PairingFlow(service: service)
        async let first: Void = flow.begin(scope: "home", node: "phone")
        async let second: Void = flow.begin(scope: "work", node: "phone")
        _ = await (first, second)
        #expect(await service.starts == 1)
        #expect(!flow.isWorking)
    }

    @Test func cancelWhileWorkingIsIgnored() async {
        let service = ScriptedPairingService(startDelay: .milliseconds(100))
        let flow = PairingFlow(service: service)
        let begin = Task { await flow.begin(scope: "home", node: "phone") }
        while !flow.isWorking {
            await Task.yield()
        }
        await flow.cancel()
        await begin.value
        #expect(flow.step == .commitment(scope: "home", text: "commitment"))
        #expect(await service.cancels == 0)
    }

    @Test func theCodeIsShownInTwoGroups() {
        #expect(PairingCodeStep.grouped("123456") == "123 456")
        #expect(PairingCodeStep.grouped("12345") == "12345")
    }

    @Test func theFirstRunTextNamesWhereTheKeyStays() {
        #expect(FirstRunView.text(isHardwareBacked: true).hasSuffix("keeps it in the Secure Enclave."))
        #expect(FirstRunView.text(isHardwareBacked: false).hasSuffix("keeps it in this device's keychain."))
    }
}
