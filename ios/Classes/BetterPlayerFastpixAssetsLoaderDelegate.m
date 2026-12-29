#import "BetterPlayerFastpixAssetsLoaderDelegate.h"

// FairPlay for FastPix. Both URLs carry a short-lived token, so neither is ever logged.
@implementation BetterPlayerFastpixAssetsLoaderDelegate {
    NSURL *_certificateURL;
    NSURL *_licenseURL;
}

- (instancetype)init:(NSURL *)certificateURL withLicenseURL:(NSURL *)licenseURL {
    self = [super init];
    _certificateURL = certificateURL;
    _licenseURL = licenseURL;
    return self;
}

- (BOOL)resourceLoader:(AVAssetResourceLoader *)resourceLoader
shouldWaitForLoadingOfRequestedResource:(AVAssetResourceLoadingRequest *)loadingRequest {
    NSURL *assetURI = loadingRequest.request.URL;
    if (![assetURI.scheme isEqualToString:@"skd"]) {
        return NO;
    }

    [self send:[NSURLRequest requestWithURL:_certificateURL] for:loadingRequest then:^(NSData *certificate) {
        NSError *error = nil;
        NSData *spc = [loadingRequest streamingContentKeyRequestDataForApp:certificate
                                                         contentIdentifier:[assetURI.absoluteString dataUsingEncoding:NSUTF8StringEncoding]
                                                                   options:nil
                                                                     error:&error];
        if (spc == nil) {
            [loadingRequest finishLoadingWithError:error];
            return;
        }

        NSMutableURLRequest *license = [NSMutableURLRequest requestWithURL:self->_licenseURL];
        license.HTTPMethod = @"POST";
        license.HTTPBody = spc;
        [license setValue:@"application/octet-stream" forHTTPHeaderField:@"Content-Type"];
        [self send:license for:loadingRequest then:^(NSData *ckc) {
            [loadingRequest.dataRequest respondWithData:ckc];
            [loadingRequest finishLoading];
        }];
    }];
    return YES;
}

- (BOOL)resourceLoader:(AVAssetResourceLoader *)resourceLoader
shouldWaitForRenewalOfRequestedResource:(AVAssetResourceRenewalRequest *)renewalRequest {
    return [self resourceLoader:resourceLoader shouldWaitForLoadingOfRequestedResource:renewalRequest];
}

// Fails the key request, which surfaces as a playback error, unless the answer is a 200 with a body.
- (void)send:(NSURLRequest *)request
         for:(AVAssetResourceLoadingRequest *)loadingRequest
        then:(void (^)(NSData *body))then {
    [[[NSURLSession sharedSession] dataTaskWithRequest:request
                                     completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error != nil || ((NSHTTPURLResponse *) response).statusCode != 200 || data.length == 0) {
            [loadingRequest finishLoadingWithError:error ?: [NSError errorWithDomain:NSURLErrorDomain
                                                                                code:NSURLErrorBadServerResponse
                                                                            userInfo:nil]];
            return;
        }
        then(data);
    }] resume];
}

@end
