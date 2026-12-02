#import "ViewController.h"
#import "YLServer.h"

@implementation ViewController {
    WKWebView *_web;
    YLServer *_server;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor whiteColor];

    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    cfg.allowsInlineMediaPlayback = YES;
    cfg.ignoresViewportScaleLimits = NO;
    cfg.websiteDataStore = [WKWebsiteDataStore defaultDataStore];

    _web = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:cfg];
    _web.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _web.navigationDelegate = self;
    _web.allowsLinkPreview = NO;
    _web.scrollView.bounces = NO;
    _web.scrollView.showsVerticalScrollIndicator = NO;
    _web.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    _web.backgroundColor = [UIColor whiteColor];
    _web.opaque = NO;
    [self.view addSubview:_web];

    [self startServerAndLoad];
}

- (void)startServerAndLoad {
    _server = [[YLServer alloc] init];
    if ([_server start]) {
        NSString *urlString = [NSString stringWithFormat:@"http://127.0.0.1:%d/index.html", _server.port];
        NSURL *url = [NSURL URLWithString:urlString];
        NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
        req.cachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
        [_web loadRequest:req];
        return;
    }
    [self loadFromBundle];
}

- (void)loadFromBundle {
    NSURL *url = [[NSBundle mainBundle] URLForResource:@"index" withExtension:@"html" subdirectory:@"www"];
    if (url == nil) { return; }
    [_web loadFileURL:url allowingReadAccessToURL:[url URLByDeletingLastPathComponent]];
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    [self loadFromBundle];
}

@end
