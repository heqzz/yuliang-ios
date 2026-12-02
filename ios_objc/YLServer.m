#import "YLServer.h"
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import <unistd.h>
#import <string.h>

@interface YLServer ()
@property (nonatomic, assign) int listenFD;
@property (nonatomic, assign) BOOL running;
- (int)openSocketOnPort:(int)want;
- (NSString *)webRoot;
- (void)respond:(int)client status:(int)status body:(NSData *)body type:(NSString *)type;
- (NSString *)mimeOf:(NSString *)path;
- (void)handleClient:(int)client;
- (void)acceptLoop;
@end

@implementation YLServer {
    dispatch_queue_t _queue;
}

- (int)openSocketOnPort:(int)want {
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) { return -1; }
    int yes = 1;
    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &yes, sizeof(yes));

    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = inet_addr("127.0.0.1");
    addr.sin_port = htons((uint16_t)want);

    if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) < 0) { close(fd); return -1; }
    if (listen(fd, 32) < 0) { close(fd); return -1; }

    struct sockaddr_in bound;
    socklen_t blen = sizeof(bound);
    if (getsockname(fd, (struct sockaddr *)&bound, &blen) < 0) { close(fd); return -1; }
    _port = ntohs(bound.sin_port);
    return fd;
}

- (BOOL)start {
    // 固定端口：origin 稳定，localStorage 才能在每次启动间延续
    int wants[4] = { 8722, 8723, 8724, 0 };
    int fd = -1;
    for (int i = 0; i < 4; i++) {
        fd = [self openSocketOnPort:wants[i]];
        if (fd > 0) { break; }
    }
    if (fd <= 0) { return NO; }

    _listenFD = fd;
    _running = YES;
    _queue = dispatch_queue_create("yuliang.server", DISPATCH_QUEUE_SERIAL);

    __weak YLServer *weakSelf = self;
    dispatch_async(_queue, ^{ [weakSelf acceptLoop]; });
    return YES;
}

- (void)stop {
    _running = NO;
    if (_listenFD > 0) { close(_listenFD); _listenFD = -1; }
}

- (void)acceptLoop {
    while (_running) {
        int fd = _listenFD;
        if (fd <= 0) { break; }
        int client = accept(fd, NULL, NULL);
        if (client < 0) {
            if (!_running) { break; }
            continue;
        }
        @autoreleasepool {
            [self handleClient:client];
        }
        close(client);
    }
}

- (NSString *)webRoot {
    NSURL *indexURL = [[NSBundle mainBundle] URLForResource:@"index" withExtension:@"html" subdirectory:@"www"];
    if (indexURL.path.length > 0) { return [indexURL.path stringByDeletingLastPathComponent]; }
    return [[NSBundle mainBundle] pathForResource:@"www" ofType:nil];
}

- (void)handleClient:(int)client {
    char buf[2048];
    ssize_t n = recv(client, buf, sizeof(buf) - 1, 0);
    if (n <= 0) { return; }
    buf[n] = 0;

    char *pathStart = strchr(buf, ' ');
    if (pathStart == NULL) { return; }
    pathStart += 1;
    char *pathEnd = strchr(pathStart, ' ');
    if (pathEnd == NULL) { return; }
    *pathEnd = 0;

    NSString *raw = [NSString stringWithUTF8String:pathStart];
    if (raw.length == 0) { return; }
    NSString *path = [raw componentsSeparatedByString:@"?"].firstObject;
    NSString *decoded = [path stringByRemovingPercentEncoding];
    if (decoded.length == 0) { decoded = @"/"; }
    if ([decoded isEqualToString:@"/"]) { decoded = @"/index.html"; }

    if ([decoded rangeOfString:@".."].location != NSNotFound) {
        [self respond:client status:403 body:nil type:nil];
        return;
    }

    NSString *root = [self webRoot];
    if (root.length == 0) {
        [self respond:client status:404 body:nil type:nil];
        return;
    }

    NSString *file = [root stringByAppendingString:decoded];
    NSData *data = [NSData dataWithContentsOfFile:file];
    if (data == nil) {
        [self respond:client status:404 body:nil type:nil];
        return;
    }
    [self respond:client status:200 body:data type:[self mimeOf:decoded]];
}

- (NSString *)mimeOf:(NSString *)path {
    NSString *ext = path.pathExtension.lowercaseString;
    if ([ext isEqualToString:@"html"] || [ext isEqualToString:@"htm"]) { return @"text/html; charset=utf-8"; }
    if ([ext isEqualToString:@"js"]) { return @"application/javascript; charset=utf-8"; }
    if ([ext isEqualToString:@"css"]) { return @"text/css; charset=utf-8"; }
    if ([ext isEqualToString:@"png"]) { return @"image/png"; }
    if ([ext isEqualToString:@"jpg"] || [ext isEqualToString:@"jpeg"]) { return @"image/jpeg"; }
    if ([ext isEqualToString:@"svg"]) { return @"image/svg+xml"; }
    if ([ext isEqualToString:@"json"]) { return @"application/json; charset=utf-8"; }
    if ([ext isEqualToString:@"woff"]) { return @"font/woff"; }
    if ([ext isEqualToString:@"woff2"]) { return @"font/woff2"; }
    return @"application/octet-stream";
}

- (void)respond:(int)client status:(int)status body:(NSData *)body type:(NSString *)type {
    NSString *reason = status == 200 ? @"OK" : (status == 403 ? @"Forbidden" : @"Not Found");
    NSString *mime = type.length > 0 ? type : @"text/plain; charset=utf-8";
    NSString *header = [NSString stringWithFormat:
        @"HTTP/1.1 %d %@\r\nContent-Type: %@\r\nContent-Length: %lu\r\nConnection: close\r\nCache-Control: no-store\r\n\r\n",
        status, reason, mime, (unsigned long)body.length];
    NSMutableData *resp = [NSMutableData dataWithData:[header dataUsingEncoding:NSUTF8StringEncoding]];
    if (body.length > 0) { [resp appendData:body]; }

    const char *bytes = resp.bytes;
    size_t left = resp.length;
    while (left > 0) {
        ssize_t written = send(client, bytes, left, 0);
        if (written <= 0) { break; }
        bytes += written;
        left -= (size_t)written;
    }
}

@end
