#import <AVFoundation/AVFoundation.h>

@interface BetterPlayerFastpixAssetsLoaderDelegate : NSObject <AVAssetResourceLoaderDelegate>

- (instancetype)init:(NSURL *)certificateURL withLicenseURL:(NSURL *)licenseURL;

@end
