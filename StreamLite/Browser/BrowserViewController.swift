import UIKit
import WebKit

final class BrowserViewController: UIViewController, UITextFieldDelegate, WKNavigationDelegate {
    private let addressField = UITextField()
    private let webView = WebViewFactory.makeDefaultWebView()
    private let progressView = UIProgressView(progressViewStyle: .bar)
    private var progressObservation: NSKeyValueObservation?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureAddressBar()
        configureWebView()
        configureProgress()
        configureToolbar()
        loadSavedHomePage()
    }

    private func configureAddressBar() {
        addressField.borderStyle = .roundedRect
        addressField.placeholder = "输入网址或搜索内容"
        addressField.autocapitalizationType = .none
        addressField.autocorrectionType = .no
        addressField.keyboardType = .URL
        addressField.returnKeyType = .go
        addressField.clearButtonMode = .whileEditing
        addressField.delegate = self
        addressField.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(addressField)

        NSLayoutConstraint.activate([
            addressField.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            addressField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            addressField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            addressField.heightAnchor.constraint(equalToConstant: 38)
        ])
    }

    private func configureWebView() {
        webView.navigationDelegate = self
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: addressField.bottomAnchor, constant: 8),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -48)
        ])

        progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] observedWebView, _ in
            DispatchQueue.main.async {
                self?.progressView.progress = Float(observedWebView.estimatedProgress)
                self?.progressView.isHidden = observedWebView.estimatedProgress >= 1
            }
        }
    }

    private func configureProgress() {
        progressView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(progressView)
        NSLayoutConstraint.activate([
            progressView.topAnchor.constraint(equalTo: addressField.bottomAnchor, constant: 6),
            progressView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            progressView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    private func configureToolbar() {
        let back = UIButton(type: .system)
        back.setTitle("‹", for: .normal)
        back.titleLabel?.font = .systemFont(ofSize: 30, weight: .regular)
        back.addTarget(self, action: #selector(goBack), for: .touchUpInside)

        let forward = UIButton(type: .system)
        forward.setTitle("›", for: .normal)
        forward.titleLabel?.font = .systemFont(ofSize: 30, weight: .regular)
        forward.addTarget(self, action: #selector(goForward), for: .touchUpInside)

        let reload = UIButton(type: .system)
        reload.setTitle("刷新", for: .normal)
        reload.addTarget(self, action: #selector(reloadPage), for: .touchUpInside)

        let awake = UIButton(type: .system)
        awake.setTitle("常亮", for: .normal)
        awake.addTarget(self, action: #selector(toggleKeepAwake), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [back, forward, reload, awake])
        stack.axis = .horizontal
        stack.distribution = .equalSpacing
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            stack.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    private func loadSavedHomePage() {
        if let saved = UserDefaults.standard.string(forKey: "homeURL"),
           let url = URL(string: saved), url.scheme != nil {
            webView.load(URLRequest(url: url))
            addressField.text = saved
        }
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        guard let raw = textField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else { return true }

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
    }

    @objc private func goBack() { if webView.canGoBack { webView.goBack() } }
    @objc private func goForward() { if webView.canGoForward { webView.goForward() } }
    @objc private func reloadPage() { webView.reload() }
    @objc private func toggleKeepAwake() {
        PowerManager.shared.keepScreenAwake.toggle()
    }
}
