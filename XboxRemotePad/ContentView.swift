import SwiftUI
import WebKit
import GameController

struct ContentView: View {
    @StateObject private var gamepad = VirtualGamepadManager()
    @StateObject private var settings = PadSettings()

    var body: some View {
        ZStack {
            XboxRemoteWebView(gamepad: gamepad)
                .ignoresSafeArea()

            if gamepad.isVisible {
                VirtualGamepadOverlay(gamepad: gamepad, settings: settings)
            }

            VStack {
                if settings.isEditMode {
                    SingleButtonEditorBar(settings: settings)
                        .padding(.top, 12)
                        .padding(.horizontal, 24)
                } else {
                    HStack(spacing: 10) {
                        Spacer()

                        Button {
                            gamepad.isVisible = true
                            settings.isEditMode = true
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                                .font(.title3)
                                .foregroundStyle(.white)
                                .padding(10)
                                .background(.black.opacity(0.45), in: Circle())
                        }

                        Button {
                            gamepad.isVisible.toggle()
                        } label: {
                            Image(systemName: gamepad.isVisible ? "gamecontroller.fill" : "gamecontroller")
                                .font(.title3)
                                .foregroundStyle(.white)
                                .padding(10)
                                .background(.black.opacity(0.45), in: Circle())
                        }
                    }
                    .padding(.top, 12)
                    .padding(.trailing, 16)
                }

                Spacer()
            }
        }
        .statusBarHidden(true)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            HapticManager.prepare()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }
}

struct XboxRemoteWebView: UIViewControllerRepresentable {
    let gamepad: VirtualGamepadManager

    func makeUIViewController(context: Context) -> XboxWebViewController {
        let vc = XboxWebViewController()
        vc.gamepad = gamepad
        return vc
    }

    func updateUIViewController(_ uiViewController: XboxWebViewController, context: Context) {}
}

final class XboxWebViewController: GCEventViewController {
    var gamepad: VirtualGamepadManager?
    private var webView: WKWebView!

    override var prefersHomeIndicatorAutoHidden: Bool { true }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.controllerUserInteractionEnabled = false

        let userScript = WKUserScript(
            source: VirtualGamepadManager.injectionScript,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )

        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.addUserScript(userScript)

        webView = WKWebView(frame: view.bounds, configuration: config)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isOpaque = false
        webView.backgroundColor = .black

        gamepad?.webView = webView
        view.addSubview(webView)

        if let url = URL(string: "https://www.xbox.com/remoteplay") {
            webView.load(URLRequest(url: url))
        }
    }
}
