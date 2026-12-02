import UIKit
import WebKit

final class ViewController: UIViewController, WKNavigationDelegate, UIScrollViewDelegate {
    private var web: WKWebView!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.ignoresViewportScaleLimits = false

        web = WKWebView(frame: view.bounds, configuration: cfg)
        web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        web.navigationDelegate = self
        web.scrollView.bounces = false
        web.scrollView.delegate = self
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.showsVerticalScrollIndicator = false
        web.backgroundColor = .white
        web.isOpaque = false
        if #available(iOS 13.0, *) { web.underPageBackgroundColor = .white }
        view.addSubview(web)

        loadHome()
    }

    private func loadHome() {
        guard let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "www") else {
            let label = UILabel()
            label.text = "资源缺失"
            label.textAlignment = .center
            label.frame = view.bounds
            view.addSubview(label)
            return
        }
        web.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
    }

    // iOS 17 起 WebView 默认允许视口缩放导致页面被拉大，这里锁住页面尺寸
    @available(iOS 13.0, *)
    func viewForZooming(in scrollView: UIScrollView) -> UIView? { nil }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        loadHome()
    }
}
