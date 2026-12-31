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
        XCTAssertTrue(spoken("everything").isValidForUninstall(at: .away))
        XCTAssertFalse(spoken("X").isValidForUninstall(at: .away))
    }

    static let post = """
    I used to think that being busy meant I was doing well. Every gap in the day got a tab, a feed or a message, \
    and by dinner I could not say what any of it had been for. Last spring my phone broke for four days. I walked to \
    the store without a podcast and noticed that the bakery on our corner had changed its sign. Small thing, but it \
    bothered me, because the woman there told me it had been up since January.

    So now I leave one hour empty after lunch. Sometimes I read, often I stare out of the window like a cat. The odd \
    part is that my best ideas for work show up in that hour, never at the desk. I doubt this is a trick that fits \
    everybody. Parents of small children would laugh at me. Still, I would tell a younger me to protect boredom the \
    way he protects sleep, since both look useless from outside and both hold up the rest of the week.
    """

    func testPost() {
        XCTAssertNil(Post.problem(with: Self.post))
        XCTAssertEqual(Post.problem(with: "work"), .tooShort(remaining: 796))
        XCTAssertNotNil(Post.problem(with: String(repeating: " ", count: 1400)))
        XCTAssertEqual(Post.problem(with: String(repeating: "a", count: 900)), .notRealSentences)
        XCTAssertEqual(Post.problem(with: String(repeating: "let me in ", count: 90)), .notRealSentences)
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
