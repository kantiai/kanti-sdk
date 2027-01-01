#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface KantiNativeBridge : NSObject
+ (void)warmUp;
+ (nullable NSData *)sayPcmData:(NSString *)text seed:(uint32_t)seed speed:(float)speed error:(NSError **)error;
+ (NSInteger)streamPcm:(NSString *)text
                  seed:(uint32_t)seed
                 speed:(float)speed
               onChunk:(void (^)(NSData *chunk))onChunk
                 error:(NSError **)error;
@end

NS_ASSUME_NONNULL_END
