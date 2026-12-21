import UIKit
import WebKit

final class BrowserViewController: UIViewController, UITextFieldDelegate, WKNavigationDelegate {
    private let addressField = UITextField()
    private let webView = WebViewFactory.makeDefaultWebView()
    private let progressView = UIProgressView(progressViewStyle: .bar)
    private let toolbar = UIView()
    private let exitFullscreenButton = UIButton(type: .system)
    private let addressRevealButton = UIButton(type: .system)

    private let awakeButton = UIButton(type: .system)
    private var progressObservation: NSKeyValueObservation?
    private var isPerformingBrowserHistoryNavigation = false
    private var normalWebViewConstraints: [NSLayoutConstraint] = []
    private var compactWebViewConstraints: [NSLayoutConstraint] = []
    private var fullscreenWebViewConstraints: [NSLayoutConstraint] = []
    private var isFullscreen = false
    private var isAddressBarHidden = false
    private var addressFieldTrailingConstraint: NSLayoutConstraint?

    override var prefersStatusBarHidden: Bool { isFullscreen }
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        // Add every view referenced by the WebView constraints before activating them.
        configureAddressBar()
        configureProgress()
        configureToolbar()
        configureWebView()
        configureFullscreenExitButton()
        configureAddressRevealButton()

        loadSavedHomePage()
        updateAwakeButton()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateAwakeButton()
    }

    private func configureAddressBar() {
        addressField.borderStyle = .roundedRect
        addressField.backgroundColor = UIColor(white: 0.12, alpha: 1)
        addressField.textColor = .white
        addressField.tintColor = .white
        addressField.keyboardAppearance = .dark
        addressField.font = .systemFont(ofSize: 14)
        addressField.placeholder = "输入网址或搜索内容"
        addressField.autocapitalizationType = .none
        addressField.autocorrectionType = .no
        addressField.keyboardType = .URL
        addressField.returnKeyType = .go
        addressField.clearButtonMode = .whileEditing
        addressField.delegate = self
        addressField.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(addressField)

        addressFieldTrailingConstraint = addressField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8)
        NSLayoutConstraint.activate([
            addressField.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 3),
            addressField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            addressFieldTrailingConstraint!,
            addressField.heightAnchor.constraint(equalToConstant: 32)
        ])
    }

    private func configureWebView() {
        webView.navigationDelegate = self
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)

        normalWebViewConstraints = [
            webView.topAnchor.constraint(equalTo: progressView.bottomAnchor, constant: 1),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: toolbar.topAnchor)
        ]
        compactWebViewConstraints = [
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: toolbar.topAnchor)
        ]
        fullscreenWebViewConstraints = [
            webView.topAnchor.constraint(equalTo: view.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ]
        NSLayoutConstraint.activate(normalWebViewConstraints)

        progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] observedWebView, _ in
            DispatchQueue.main.async {
                self?.progressView.progress = Float(observedWebView.estimatedProgress)
                self?.progressView.isHidden = observedWebView.estimatedProgress >= 1 || self?.isFullscreen == true
            }
        }
    }

    private func configureProgress() {
        progressView.translatesAutoresizingMaskIntoConstraints = false
        progressView.progressTintColor = .white
        progressView.trackTintColor = UIColor(white: 0.28, alpha: 1)
        view.addSubview(progressView)
        NSLayoutConstraint.activate([
            progressView.topAnchor.constraint(equalTo: addressField.bottomAnchor, constant: 1),
            progressView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            progressView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            progressView.heightAnchor.constraint(equalToConstant: 1)
        ])
    }

    private func configureToolbar() {
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        toolbar.backgroundColor = .black
        view.addSubview(toolbar)

        let back = makeToolbarButton("‹", fontSize: 27, action: #selector(goBack))
        let forward = makeToolbarButton("›", fontSize: 27, action: #selector(goForward))
        let home = makeToolbarButton("百度", fontSize: 13, action: #selector(goHome))
        let reload = makeToolbarButton("刷新", fontSize: 12, action: #selector(reloadPage))
        let fullscreen = makeToolbarButton("全屏", fontSize: 12, action: #selector(toggleFullscreen))

        awakeButton.titleLabel?.font = .systemFont(ofSize: 11, weight: .semibold)
        awakeButton.addTarget(self, action: #selector(toggleKeepAwake), for: .touchUpInside)
        awakeButton.translatesAutoresizingMaskIntoConstraints = false

        [back, forward, home, reload, awakeButton, fullscreen].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            toolbar.addSubview($0)
            $0.heightAnchor.constraint(equalToConstant: 30).isActive = true
        }

        NSLayoutConstraint.activate([
            toolbar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            toolbar.heightAnchor.constraint(equalToConstant: 34),

            back.leadingAnchor.constraint(equalTo: toolbar.leadingAnchor, constant: 8),
            back.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            back.widthAnchor.constraint(equalToConstant: 34),

            forward.leadingAnchor.constraint(equalTo: back.trailingAnchor, constant: 4),
            forward.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            forward.widthAnchor.constraint(equalToConstant: 34),

            home.centerXAnchor.constraint(equalTo: toolbar.centerXAnchor),
            home.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            home.widthAnchor.constraint(equalToConstant: 54),

            fullscreen.trailingAnchor.constraint(equalTo: toolbar.trailingAnchor, constant: -8),
            fullscreen.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            fullscreen.widthAnchor.constraint(equalToConstant: 42),

            awakeButton.trailingAnchor.constraint(equalTo: fullscreen.leadingAnchor, constant: -4),
            awakeButton.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            awakeButton.widthAnchor.constraint(equalToConstant: 58),

            reload.trailingAnchor.constraint(equalTo: awakeButton.leadingAnchor, constant: -4),
            reload.centerYAnchor.constraint(equalTo: toolbar.centerYAnchor),
            reload.widthAnchor.constraint(equalToConstant: 42)
        ])
    }

    private func makeToolbarButton(_ title: String, fontSize: CGFloat, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: fontSize, weight: .medium)
        button.addTarget(self, action: action, for: .touchUpInside)
        button.accessibilityLabel = title
        return button
    }

    private func configureAddressRevealButton() {
        addressRevealButton.setTitle("网址", for: .normal)
        addressRevealButton.titleLabel?.font = .systemFont(ofSize: 12, weight: .semibold)
        addressRevealButton.setTitleColor(.white, for: .normal)
        addressRevealButton.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        addressRevealButton.layer.cornerRadius = 12
        addressRevealButton.contentEdgeInsets = UIEdgeInsets(top: 5, left: 9, bottom: 5, right: 9)
        addressRevealButton.addTarget(self, action: #selector(revealAddressBar), for: .touchUpInside)
        addressRevealButton.translatesAutoresizingMaskIntoConstraints = false
        addressRevealButton.isHidden = true
        view.addSubview(addressRevealButton)
        NSLayoutConstraint.activate([
            addressRevealButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 6),
            addressRevealButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8)
        ])
    }

    private func configureFullscreenExitButton() {
        exitFullscreenButton.setTitle("退出全屏", for: .normal)
        exitFullscreenButton.titleLabel?.font = .systemFont(ofSize: 12, weight: .semibold)
        exitFullscreenButton.setTitleColor(.white, for: .normal)
        exitFullscreenButton.backgroundColor = UIColor.black.withAlphaComponent(0.62)
        exitFullscreenButton.layer.cornerRadius = 14
        exitFullscreenButton.contentEdgeInsets = UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10)
        exitFullscreenButton.addTarget(self, action: #selector(toggleFullscreen), for: .touchUpInside)
        exitFullscreenButton.translatesAutoresizingMaskIntoConstraints = false
        exitFullscreenButton.isHidden = true
        view.addSubview(exitFullscreenButton)
        NSLayoutConstraint.activate([
            exitFullscreenButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            exitFullscreenButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12)
        ])
    }

    private func loadSavedHomePage() {
        if let saved = UserDefaults.standard.string(forKey: "homeURL"),
           let url = URL(string: saved), url.scheme != nil {
            webView.load(URLRequest(url: url))
            addressField.text = saved
        } else {
            goHome()
        }
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        guard let raw = textField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else {
            collapseAddressBar()
            return true
        }

        let candidate = raw.contains("://") ? raw : "https://" + raw
        if let url = URL(string: candidate), let scheme = url.scheme,
           ["http", "https"].contains(scheme.lowercased()), url.host != nil {
            webView.load(URLRequest(url: url))
            UserDefaults.standard.set(url.absoluteString, forKey: "homeURL")
        } else {
            let query = raw.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? raw
            if let url = URL(string: "https://www.google.com/search?q=" + query) {
                webView.load(URLRequest(url: url))
            }
        }
        textField.resignFirstResponder()
        return true
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        addressField.text = webView.url?.absoluteString
        isPerformingBrowserHistoryNavigation = false
        hideAddressBarAfterLoad()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        isPerformingBrowserHistoryNavigation = false
        if !isFullscreen { collapseAddressBar() }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        isPerformingBrowserHistoryNavigation = false
        if !isFullscreen { collapseAddressBar() }
    }

    private func hideAddressBarAfterLoad() {
        guard !isFullscreen, !isAddressBarHidden else { return }
        isAddressBarHidden = true
        addressField.isHidden = true
        progressView.isHidden = true
        NSLayoutConstraint.deactivate(normalWebViewConstraints)
        NSLayoutConstraint.activate(compactWebViewConstraints)
        addressRevealButton.isHidden = false
        UIView.animate(withDuration: 0.18) { self.view.layoutIfNeeded() }
    }

    @objc private func revealAddressBar() {
        guard !isFullscreen else { return }
        if isAddressBarHidden {
            isAddressBarHidden = false
            addressField.isHidden = false
            progressView.isHidden = webView.estimatedProgress >= 1
            addressRevealButton.setTitle("收起", for: .normal)
            addressRevealButton.isHidden = false
            NSLayoutConstraint.deactivate(compactWebViewConstraints)
            NSLayoutConstraint.activate(normalWebViewConstraints)
            if let oldConstraint = addressFieldTrailingConstraint {
                oldConstraint.isActive = false
            }
            addressFieldTrailingConstraint = addressField.trailingAnchor.constraint(equalTo: addressRevealButton.leadingAnchor, constant: -8)
            addressFieldTrailingConstraint?.isActive = true
            addressField.becomeFirstResponder()
        } else {
            collapseAddressBar()
        }
        UIView.animate(withDuration: 0.18) { self.view.layoutIfNeeded() }
    }

    private func collapseAddressBar() {
        guard !isFullscreen, !isAddressBarHidden else { return }
        addressField.resignFirstResponder()
        isAddressBarHidden = true
        addressField.isHidden = true
        progressView.isHidden = true
        if let oldConstraint = addressFieldTrailingConstraint {
            oldConstraint.isActive = false
        }
        addressFieldTrailingConstraint = addressField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8)
        addressFieldTrailingConstraint?.isActive = true
        addressRevealButton.setTitle("网址", for: .normal)
        addressRevealButton.isHidden = false
        NSLayoutConstraint.deactivate(normalWebViewConstraints)
        NSLayoutConstraint.activate(compactWebViewConstraints)
        UIView.animate(withDuration: 0.18) { self.view.layoutIfNeeded() }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        guard !isFullscreen else { return }

        // A browser back/forward action must remain in compact mode while WebKit
        // performs the history traversal. Ordinary new navigations still reveal
        // the address field and progress indicator until loading finishes.
        if !isPerformingBrowserHistoryNavigation && isAddressBarHidden {
            isAddressBarHidden = false
            addressField.isHidden = false
            addressRevealButton.setTitle("网址", for: .normal)
            addressRevealButton.isHidden = true
            NSLayoutConstraint.deactivate(compactWebViewConstraints)
            NSLayoutConstraint.activate(normalWebViewConstraints)
        }

        if isPerformingBrowserHistoryNavigation {
            progressView.isHidden = true
        } else {
            progressView.isHidden = false
            progressView.progress = 0
        }
    }

    @objc private func goBack() {
        guard webView.canGoBack else { return }
        isPerformingBrowserHistoryNavigation = true
        collapseAddressBar()
        webView.goBack()
    }

    @objc private func goForward() {
        guard webView.canGoForward else { return }
        isPerformingBrowserHistoryNavigation = true
        collapseAddressBar()
        webView.goForward()
    }

    @objc private func goHome() {
        let url = URL(string: "https://www.baidu.com")!
        webView.load(URLRequest(url: url))
        addressField.text = url.absoluteString
    }

    @objc private func reloadPage() { webView.reload() }

    @objc private func toggleKeepAwake() {
        PowerManager.shared.keepScreenAwake.toggle()
        updateAwakeButton()
    }

    private func updateAwakeButton() {
        let enabled = PowerManager.shared.keepScreenAwake
        awakeButton.setTitle(enabled ? "常亮：开" : "常亮：关", for: .normal)
        awakeButton.setTitleColor(enabled ? .systemGreen : .secondaryLabel, for: .normal)
        awakeButton.backgroundColor = enabled
            ? UIColor.systemGreen.withAlphaComponent(0.18)
            : UIColor(white: 0.18, alpha: 1)
        awakeButton.layer.cornerRadius = 7
        awakeButton.accessibilityValue = enabled ? "已开启" : "已关闭"
    }

    @objc private func toggleFullscreen() {
        isFullscreen.toggle()
        if isFullscreen {
            NSLayoutConstraint.deactivate(normalWebViewConstraints)
            NSLayoutConstraint.activate(fullscreenWebViewConstraints)
        } else {
            NSLayoutConstraint.deactivate(fullscreenWebViewConstraints)
            if isAddressBarHidden {
                NSLayoutConstraint.activate(compactWebViewConstraints)
            } else {
                NSLayoutConstraint.activate(normalWebViewConstraints)
            }
        }

        if isFullscreen {
            addressField.isHidden = true
            progressView.isHidden = true
            addressRevealButton.isHidden = true
        } else {
            addressField.isHidden = isAddressBarHidden
            progressView.isHidden = isAddressBarHidden || webView.estimatedProgress >= 1
            addressRevealButton.isHidden = !isAddressBarHidden
        }
        toolbar.isHidden = isFullscreen
        exitFullscreenButton.isHidden = !isFullscreen
        setNeedsStatusBarAppearanceUpdate()
        UIView.animate(withDuration: 0.2) { self.view.layoutIfNeeded() }
    }
}
