import Testing
@testable import WinkBridge

struct DesktopObservationWindowTitleAgreementTests {
    @Test
    func `identical titles agree`() {
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Report", "Report", applicationName: "TextEdit"))
    }

    @Test
    func `accessibility title with application suffix matches bare window-server title`() {
        // Chrome reports "Document - Google Chrome" through Accessibility while CoreGraphics
        // reports the bare "Document"; both identify the same window.
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "SM100 - DeepSeek - Google Chrome",
            "SM100 - DeepSeek",
            applicationName: "Google Chrome"))
    }

    @Test
    func `window-server title with application suffix matches bare accessibility title`() {
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "SM100 - DeepSeek",
            "SM100 - DeepSeek - Google Chrome",
            applicationName: "Google Chrome"))
    }

    @Test
    func `surrounding whitespace is ignored`() {
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "  Report  ", "Report", applicationName: "TextEdit"))
    }

    @Test
    func `different documents are rejected`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Document A - Google Chrome", "Document B", applicationName: "Google Chrome"))
    }

    @Test
    func `suffix naming a different application is rejected`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Doc - Safari", "Doc", applicationName: "Google Chrome"))
    }

    @Test
    func `suffix without the separator space is rejected`() {
        // "Doc - Chrome" is not the documented " - <applicationName>" form for "Google Chrome",
        // and it is not the localized profile decoration " - Chrome - {profile}" either.
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Doc - Chrome", "Doc", applicationName: "Google Chrome"))
    }

    @Test
    func `prefix collision is rejected`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "DocX - Google Chrome", "Doc", applicationName: "Google Chrome"))
    }

    @Test
    func `empty candidate is rejected`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "", "Doc", applicationName: "Google Chrome"))
    }

    @Test
    func `suffix difference without a known application name is rejected`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Doc - Google Chrome", "Doc", applicationName: nil))
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Doc - Google Chrome", "Doc", applicationName: "   "))
    }

    // MARK: - Localized Chrome profile decoration

    /// Korean stable Chrome (multiple profiles) exposes
    /// "{page} - Chrome - {profile}" through Accessibility while CoreGraphics keeps "{page}".
    /// The macOS application name remains "Google Chrome".
    @Test
    func `localized chrome profile title matches the bare document title`() {
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Wink title test - Chrome - Work",
            "Wink title test",
            applicationName: "Google Chrome"))
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "  Wink title test - Chrome - Work  ",
            "Wink title test",
            applicationName: "Google Chrome"))
    }

    @Test
    func `localized chrome profile title matches regardless of argument order`() {
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Wink title test",
            "Wink title test - Chrome - Work",
            applicationName: "Google Chrome"))
    }

    @Test
    func `localized chrome profile title keeps a different document rejected`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Document A - Chrome - Work",
            "Document B",
            applicationName: "Google Chrome"))
    }

    @Test
    func `localized chrome profile decoration does not match a partial document`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Wink title test - Chrome - Work",
            "Wink",
            applicationName: "Google Chrome"))
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "DocX - Chrome - Work",
            "Doc",
            applicationName: "Google Chrome"))
    }

    @Test
    func `localized chrome profile decoration is tied to google chrome`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Wink title test - Chrome - Work",
            "Wink title test",
            applicationName: "Safari"))
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Wink title test - Chrome - Work",
            "Wink title test",
            applicationName: "Google Chrome Canary"))
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Wink title test - Chrome - Work",
            "Wink title test",
            applicationName: nil))
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Wink title test - Chrome - Work",
            "Wink title test",
            applicationName: "   "))
    }

    @Test
    func `empty chrome profile decoration is rejected`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Doc - Chrome -",
            "Doc",
            applicationName: "Google Chrome"))
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Doc - Chrome -   ",
            "Doc",
            applicationName: "Google Chrome"))
    }

    @Test
    func `a different title that merely contains the chrome profile marker is rejected`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Doc - Chrome - Work - extra",
            "Doc - Chrome - Work",
            applicationName: "Google Chrome"))
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Wink title test \u{2013} Chrome \u{2013} Work",
            "Wink title test",
            applicationName: "Google Chrome"))
    }

    /// The profile marker is removed before middle-elision, so a long AX title
    /// "{page} - Chrome - {profile}" still agrees with a WindowServer-elided "{page}".
    @Test
    func `localized chrome profile decoration matches an elided document title`() {
        let decorated = "Guide for authors - Linguistics and Education | Elsevier - Chrome - Work"
        let elided = "Guide for authors - Linguistics \u{2026} | Elsevier"
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            decorated,
            elided,
            applicationName: "Google Chrome"))
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            elided,
            decorated,
            applicationName: "Google Chrome"))
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            decorated,
            "Guide for authors - Linguistics \u{2026} | Somewhere else",
            applicationName: "Google Chrome"))
    }

    /// " - Google Chrome" inside the page is document text. Stripping it before the profile
    /// grammar would turn the CoreGraphics title into "Download" and reject the real pair.
    @Test
    func `localized chrome profile decoration preserves a document ending in the application name`() {
        let decorated = "Download - Google Chrome - Chrome - Work"
        let document = "Download - Google Chrome"
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            decorated,
            document,
            applicationName: "Google Chrome"))
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            document,
            decorated,
            applicationName: "Google Chrome"))
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            decorated,
            "Download",
            applicationName: "Google Chrome"))
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            decorated,
            "Upload - Google Chrome",
            applicationName: "Google Chrome"))
    }

    /// A profile whose name is the application name must stay part of the decoration.
    @Test
    func `localized chrome profile decoration keeps an opaque profile named google chrome`() {
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Doc - Chrome - Google Chrome",
            "Doc",
            applicationName: "Google Chrome"))
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Doc",
            "Doc - Chrome - Google Chrome",
            applicationName: "Google Chrome"))
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Doc - Chrome - Google Chrome",
            "Doc - Google Chrome",
            applicationName: "Google Chrome"))
    }

    // MARK: - WindowServer middle elision

    /// Captured from a live Chrome window: CoreGraphics elides the middle of the long title
    /// with a single U+2026 while Accessibility retains the full text and its app suffix.
    private static let elidedTitle =
        "Guide for authors - Linguistics \u{2026} | ScienceDirect.com by Elsevier"
    private static let fullAccessibilityTitle =
        "Guide for authors - Linguistics and Education - ISSN 0898-5898 | " +
        "ScienceDirect.com by Elsevier - Google Chrome"

    @Test
    func `window-server elided title matches the full accessibility title`() {
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            Self.fullAccessibilityTitle,
            Self.elidedTitle,
            applicationName: "Google Chrome"))
    }

    @Test
    func `elided title matches the full title regardless of argument order`() {
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            Self.elidedTitle,
            Self.fullAccessibilityTitle,
            applicationName: "Google Chrome"))
    }

    /// Regression: when both layers carry a U+2026, a miss in the first orientation must not
    /// prevent the reverse orientation from matching.
    @Test
    func `elided title matches when both sides contain an ellipsis`() {
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Weekly digest \u{2026} issue 42 and more | Example.com - Google Chrome",
            "Weekly digest \u{2026} issue 42 and \u{2026} | Example.com",
            applicationName: "Google Chrome"))
    }

    @Test
    func `elided titles whose fragments are reordered are rejected`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Weekly digest \u{2026} issue 42 and more | Example.com - Google Chrome",
            "issue 42 and \u{2026} Weekly digest | Example.com",
            applicationName: "Google Chrome"))
    }

    @Test
    func `elided title with unrelated visible fragments is rejected`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Unrelated heading \u{2026} Nope", Self.fullAccessibilityTitle, applicationName: "Google Chrome"))
    }

    @Test
    func `elided title whose tail does not match is rejected`() {
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Guide for authors \u{2026} Different site", Self.fullAccessibilityTitle, applicationName: "Google Chrome"))
    }

    @Test
    func `elided title without a known application name is rejected`() {
        // Without the application name the Accessibility suffix cannot be stripped, so the
        // elided tail cannot be proven to belong to the same title.
        #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            Self.elidedTitle, Self.fullAccessibilityTitle, applicationName: nil))
    }

    @Test
    func `edge or doubled ellipses are not middle elision`() {
        for elided in [
            "Report \u{2026} Site \u{2026}",
            "\u{2026} Report \u{2026} Site",
            "Report \u{2026}\u{2026} Site",
        ] {
            #expect(!WinkBridgeDesktopObservationBinding.windowTitlesAgree(
                elided,
                "Report confidential Site",
                applicationName: nil))
        }
        #expect(WinkBridgeDesktopObservationBinding.windowTitlesAgree(
            "Report \u{2026} Site",
            "Report confidential Site",
            applicationName: nil))
    }
}
