#import <Foundation/Foundation.h>

@interface YLServer : NSObject
@property (nonatomic, readonly) int port;
- (BOOL)start;
- (void)stop;
@end
