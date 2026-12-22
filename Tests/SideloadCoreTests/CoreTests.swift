import Foundation
import Testing
@testable import SideloadCore

private func app(_ id: String) -> InstalledApp { InstalledApp(bundleID: id, name: id, version: "1") }
private func profile(_ target: String, _ time: Double) -> Profile {
    Profile(name: "iOS Team Provisioning Profile: \(target)", expires: Date(timeIntervalSince1970: time))
}

@Test func latestProfileWinsAndSoonestAppSortsFirst() {
    let result = ExpiryMatcher.match(
        apps: [app("a.none"), app("a.late"), app("a.soon")],
        profiles: [profile("a.late", 900), profile("a.soon", 100), profile("a.soon", 200)])
    #expect(result.map(\.id) == ["a.soon", "a.late", "a.none"])
    #expect(result[0].expires == Date(timeIntervalSince1970: 200))
    #expect(result[2].expires == nil)
}

@Test func exactProfileBeatsWildcard() {
    let result = ExpiryMatcher.match(
        apps: [app("a.one"), app("a.two"), app("b.one")],
        profiles: [profile("a.*", 500), profile("a.one", 100)])
    let expiry = Dictionary(uniqueKeysWithValues: result.map { ($0.id, $0.expires?.timeIntervalSince1970) })
    #expect(expiry["a.one"] == .some(100))
    #expect(expiry["a.two"] == .some(500))
    #expect(expiry["b.one"] == .some(nil))
}

@Test func parsesOnlyPairedPhysicalDevices() throws {
    let json = """
    {"result":{"devices":[
      {"identifier":"x","properties":{"hardware":{"udid":"U1","reality":"physical","deviceType":"iPhone","marketingName":"iPhone 15"},
        "connection":{"pairingState":"paired","lastConnectionDate":5},"state":{"name":"Phone"}}},
      {"identifier":"y","properties":{"hardware":{"reality":"simulated","deviceType":"iPhone"}}}
    ]}}
    """
    let devices = try DeviceControlParser.devices(from: Data(json.utf8))
    #expect(devices == [Device(id: "U1", name: "Phone", model: "iPhone 15", lastConnected: 5)])
}

@Test func parsesProfileDates() throws {
    let json = #"{"result":{"provisioningProfiles":[{"name":"P","expirationDate":"2027-12-21T22:27:54.000Z"}]}}"#
    let profiles = try DeviceControlParser.profiles(from: Data(json.utf8))
    #expect(profiles.first?.expires == Date(timeIntervalSince1970: 1_829_428_074))
}
