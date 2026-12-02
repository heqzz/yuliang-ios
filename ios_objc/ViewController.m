#import "ViewController.h"

@implementation ViewController {
    WKWebView *_web;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor whiteColor];

    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    cfg.allowsInlineMediaPlayback = YES;
    cfg.ignoresViewportScaleLimits = NO;

    _web = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:cfg];
    _web.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _web.navigationDelegate = self;
    _web.scrollView.bounces = NO;
    _web.scrollView.showsVerticalScrollIndicator = NO;
    _web.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    _web.backgroundColor = [UIColor whiteColor];
    _web.opaque = NO;

    [self.view addSubview:_web];
    [self loadHome];
}

- (void)loadHome {
    NSURL *url = [[NSBundle mainBundle] URLForResource:@"index" withExtension:@"html" subdirectory:@"www"];
    if (url == nil) {
        url = [[NSBundle mainBundle] URLForResource:@"index" withExtension:@"html"];
    }
    if (url == nil) {
        return;
    }
    [_web loadFileURL:url allowingReadAccessToURL:[url URLByDeletingLastPathComponent]];
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    [self loadHome];
}

@end
