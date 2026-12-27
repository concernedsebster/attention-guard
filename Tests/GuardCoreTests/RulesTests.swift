import XCTest
@testable import GuardCore

final class RulesTests: XCTestCase {
    func site(_ id: String) -> Site { SiteCatalog.site(id: id)! }

    func testPhraseAcceptsRealTranscripts() {
        let cases: [(String, String)] = [
            ("linkedin", "I'm being naughty, and I want to use LinkedIn."),
            ("linkedin", "I’m being naughty and I want to use linked in"),
            ("youtube", "I'm being naughty and I want to use you tube"),
            ("x", "I'm being naughty, and I want to use X."),
            ("x", "I'm being naughty and I want to use ex"),
            ("substack", "being naughty and I wanna use sub stack"),
            ("facebook", "um I am being naughty and I want to use Facebook please"),
            ("linkedin", "I'm being knotty and I want to use LinkedIn"),
            ("tiktok", "I'm being naughty and I want to use Tik Tok"),
        ]
        for (id, heard) in cases { XCTAssertTrue(Phrase.matches(heard, site: site(id)), heard) }
    }

    func testPhraseRejects() {
        let cases: [(String, String)] = [
            ("linkedin", ""),
            ("linkedin", "LinkedIn"),
            ("linkedin", "I want to use LinkedIn"),
            ("linkedin", "I'm being very good and I want to use LinkedIn"),
            ("linkedin", "I'm being naughty and I want to use YouTube"),
            ("linkedin", "I'm being naughty and I want to use"),
            ("x", "I'm being naughty and I want to use Netflix"),
            ("x", "I'm being naughty and I want to use LinkedIn"),
        ]
        for (id, heard) in cases { XCTAssertFalse(Phrase.matches(heard, site: site(id)), heard) }
    }

    func testCustomSitePhrase() {
        let custom = SiteCatalog.resolve("news.ycombinator.com")!
        XCTAssertTrue(Phrase.matches("I'm being naughty and I want to use news dot why combinator", site: custom))
        XCTAssertFalse(Phrase.matches("I'm being naughty and I want to use", site: custom))
    }

    func testUninstallProof() {
        XCTAssertTrue(spoken("everything").isValidForUninstall)
        XCTAssertFalse(spoken("X").isValidForUninstall)
    }

    static let reason = """
    I need to reply to a recruiter who wrote to me yesterday about the design job in Austin. I will open my \
    messages, send her two times that work for a call next week, and then close the tab. I will not read the \
    feed or look at notifications while I am there today.
    """

    func testReason() {
        XCTAssertNil(Reason.problem(with: Self.reason))
        XCTAssertEqual(Reason.problem(with: "work"), .tooShort(remaining: 246))
        XCTAssertNotNil(Reason.problem(with: String(repeating: " ", count: 400)))
        XCTAssertEqual(Reason.problem(with: String(repeating: "a", count: 300)), .notRealSentences)
        XCTAssertEqual(Reason.problem(with: String(repeating: "let me in ", count: 30)), .notRealSentences)
    }

    func testHostsSectionWithoutEndMarkerKeepsUserLines() {
        let broken = HostsFile.begin + "\n0.0.0.0\tx.com\n10.0.0.5 nas\n127.0.0.1 localhost\n"
        XCTAssertEqual(HostsFile.removingSection(from: broken), "10.0.0.5 nas\n127.0.0.1 localhost\n")
    }

    func testHostNames() {
        XCTAssertEqual(HostName.clean(" HTTPS://www.Reddit.com:443/r/all "), "www.reddit.com")
        for bad in ["", "localhost", "a b.com", "x.com\n", "-a.com", "1.2.3.4", "ex*mple.com", "a..com", "é.com", "x.com;rm"] {
            XCTAssertFalse(HostName.isValid(bad), bad)
        }
    }

    func testTypedAddress() {
        XCTAssertEqual(AddressCheck("https://www.nytimes.com/games", listed: []),
                       .site(Site(id: "nytimes.com", name: "nytimes.com", hosts: ["nytimes.com", "www.nytimes.com"])))
        XCTAssertEqual(AddressCheck("old.reddit.com", listed: ["x"]), .site(site("reddit")))
        for (input, listed) in [("twitter.com", ["x"]), ("www.nytimes.com", ["nytimes.com"]), ("news", []), ("two words.com", []),
                                ("", []), ("icloud.com", [])] {
            guard case .problem = AddressCheck(input, listed: listed) else { return XCTFail(input) }
        }
    }

    func testFirewallAddresses() {
        XCTAssertTrue(PacketFilter.isOwned("157.240.11.35"))
        XCTAssertTrue(PacketFilter.isOwned("2a03:2880:f365:1:face:b00c:0:25de"))
        XCTAssertFalse(PacketFilter.isOwned("104.18.41.41"))
        for local in ["0.0.0.0", "::", "127.0.0.1", "192.168.1.1", "10.1.1.1", "fe80::1", "::1", "star.facebook.com"] {
            XCTAssertFalse(PacketFilter.isPublic(local), local)
        }
        XCTAssertEqual(PacketFilter.rules(blocking: ["192.168.1.1"]), "")
    }

    func testCatalogHostsAreValid() {
        for site in SiteCatalog.all {
            for host in site.hosts { XCTAssertTrue(HostName.isValid(host), host) }
        }
        XCTAssertEqual(SiteCatalog.resolve("www.youtube.com")?.id, "youtube")
        XCTAssertEqual(SiteCatalog.resolve(" Reddit ")?.id, "reddit")
    }

    func testQuoting() {
        XCTAssertEqual(Shell.quote("/A b/it's"), "'/A b/it'\\''s'")
        XCTAssertEqual(Shell.appleScriptString("a\"b\\"), "\"a\\\"b\\\\\"")
    }
}
