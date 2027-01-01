#import "KantiNativeBridge.h"
#include "../cpp/KantiTtsCore.hpp"

@implementation KantiNativeBridge

+ (void)warmUp {
    kanti::warmUp();
}

+ (nullable NSData *)sayPcmData:(NSString *)text seed:(uint32_t)seed speed:(float)speed error:(NSError **)error {
    try {
        auto pcm = kanti::sayPcm(std::string(text.UTF8String), seed, speed);
        return [NSData dataWithBytes:pcm.data() length:pcm.size() * sizeof(int16_t)];
    } catch (const std::exception &ex) {
        if (error) {
            *error = [NSError errorWithDomain:@"KantiTts"
                                         code:-3
                                     userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithUTF8String:ex.what()]}];
        }
        return nil;
    }
}

+ (NSInteger)streamPcm:(NSString *)text
                  seed:(uint32_t)seed
                 speed:(float)speed
               onChunk:(void (^)(NSData *chunk))onChunk
                 error:(NSError **)error {
    try {
        int total = kanti::streamPcm(
            std::string(text.UTF8String),
            seed,
            [onChunk](const int16_t *pcm, int count) {
                if (onChunk && count > 0) {
                    NSData *data = [NSData dataWithBytes:pcm length:(NSUInteger)count * sizeof(int16_t)];
                    onChunk(data);
                }
            },
            speed
        );
        return (NSInteger)total;
    } catch (const std::exception &ex) {
        if (error) {
            *error = [NSError errorWithDomain:@"KantiTts"
                                         code:-3
                                     userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithUTF8String:ex.what()]}];
        }
        return -1;
    }
}

@end
