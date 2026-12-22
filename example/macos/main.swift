// Beispiel-App „UFDemo“: minimale Cocoa + WKWebView-Hülle mit eingebautem UpdateFeature.
// Zeigt, welche Stellen eine eigene App braucht – alles mit „// UF:“ markiert.
//
// Bauen:  cd example && ../scripts/build_mac_app.sh   (liest example/updatefeature.config)

import Cocoa
import WebKit

final class AppDelegate: NSObject, NSApplicationDelegate, WKScriptMessageHandler {
    var window: NSWindow!
    var webView: WKWebView!

    // UF: 1) Updater anlegen – Name der App + GitHub-Repository mit den Releases
    let updater = UpdateManager(config: {
        var c = UpdateConfig(appName: "UFDemo", githubRepo: "DEIN_GITHUB_NAME/UFDemo")   // Platzhalter – eigenes Repo eintragen
        c.envPrefix = "UFDEMO"            // Testschalter: UFDEMO_NO_GH=1, UFDEMO_TEST_HANG=1
        return c
    }())

    func applicationDidFinishLaunching(_ notification: Notification) {
        let controller = WKUserContentController()
        // UF: 2) Nachrichten-Namen registrieren
        for name in UpdateManager.messageNames { controller.add(self, name: name) }
        // UF: 3) Version & „nativ“-Kennung vor dem Laden bereitstellen
        controller.addUserScript(WKUserScript(source: updater.bootstrapJS(), injectionTime: .atDocumentStart, forMainFrameOnly: true))

        let config = WKWebViewConfiguration()
        config.userContentController = controller
        webView = WKWebView(frame: .zero, configuration: config)

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 900, height: 620),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.title = "UFDemo"
        window.contentView = webView
        window.center()
        window.makeKeyAndOrderFront(nil)

        // UF: 4) WebView & Fenster bekannt machen (für Fortschritt, Dialoge)
        updater.webView = webView
        updater.window = window
        // Optional: eigene Datensicherung vor dem Update-Neustart
        // updater.prepareForQuit = { done in saveEverything(); done() }

        if let dir = Bundle.main.resourceURL?.appendingPathComponent("app", isDirectory: true) {
            webView.loadFileURL(dir.appendingPathComponent("index.html"), allowingReadAccessTo: dir)
        }
        buildMenu()
        NSApp.activate(ignoringOtherApps: true)

        // UF: 5) Beim Start: Ergebnis des letzten Updates auswerten, ggf. „In Programme verschieben“
        updater.runLaunchChecks()
    }

    // UF: 6) Nachrichten an den Updater weiterreichen
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if updater.handle(message) { return }
        // … eigene Nachrichten der App …
    }

    // UF: 7) Beim Update-Neustart nicht blockieren
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if updater.isTerminatingForUpdate { return .terminateNow }
        // … eigene Speichern-Logik der App (ggf. .terminateLater + NSApp.reply) …
        return .terminateNow
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    // UF: 8) Menüpunkt „Nach Updates suchen…“
    @objc func checkForUpdates() { updater.triggerManualCheck() }

    func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Über UFDemo", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(withTitle: "Nach Updates suchen…", action: #selector(checkForUpdates), keyEquivalent: "u")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "UFDemo beenden", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)
        NSApp.mainMenu = main
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
