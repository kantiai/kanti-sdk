#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface KantiNativeBridge : NSObject
+ (void)warmUp;
+ (nullable NSData *)sayPcmData:(NSString *)text seed:(uint32_t)seed error:(NSError **)error;
+ (NSInteger)streamPcm:(NSString *)text
                  seed:(uint32_t)seed
               onChunk:(void (^)(NSData *chunk))onChunk
                 error:(NSError **)error;
@end

NS_ASSUME_NONNULL_END
