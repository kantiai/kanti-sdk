#import <React/RCTBridgeModule.h>
#import <React/RCTEventEmitter.h>
#import "KantiNativeBridge.h"
#import <AVFoundation/AVFoundation.h>
#ifdef RCT_NEW_ARCH_ENABLED
#import <KantiTtsSpec/KantiTtsSpec.h>
#endif

@interface KantiTtsTurboModule : RCTEventEmitter
#ifdef RCT_NEW_ARCH_ENABLED
<NativeKantiTtsSpec>
#else
<RCTBridgeModule>
#endif
@end

@implementation KantiTtsTurboModule {
    dispatch_queue_t _workerQueue;
    NSLock *_audioLock;
    AVAudioEngine *_engine;
    AVAudioPlayerNode *_playerNode;
    uint64_t _generation;
    BOOL _hasListeners;
}

RCT_EXPORT_MODULE(KantiTts)

+ (BOOL)requiresMainQueueSetup {
    return NO;
}

- (NSArray<NSString *> *)supportedEvents {
    return @[@"onKantiChunk"];
}

- (void)startObserving {
    _hasListeners = YES;
}

- (void)stopObserving {
    _hasListeners = NO;
}

- (instancetype)init {
    if (self = [super init]) {
        _workerQueue = dispatch_queue_create("com.kantiai.rn.turbomodule", DISPATCH_QUEUE_SERIAL);
        _audioLock = [[NSLock alloc] init];
        _generation = 0;
        _hasListeners = NO;
    }
    return self;
}

- (NSDictionary *)constantsToExport {
    return @{
        @"sampleRate": @24000,
        @"defaultSeed": @(0x5EED1234)
    };
}

- (NSDictionary *)getConstants {
    return [self constantsToExport];
}

#ifdef RCT_NEW_ARCH_ENABLED
- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params {
    return std::make_shared<facebook::react::NativeKantiTtsSpecJSI>(params);
}
#endif

- (void)deactivateSessionIfCurrent:(uint64_t)gen {
    [_audioLock lock];
    BOOL current = (_generation == gen);
    [_audioLock unlock];
    if (current) {
        [[AVAudioSession sharedInstance]
            setActive:NO
          withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation
                error:nil];
    }
}

RCT_EXPORT_METHOD(warmUp:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject) {
    (void)reject;
    dispatch_async(_workerQueue, ^{
        [KantiNativeBridge warmUp];
        resolve(nil);
    });
}

RCT_EXPORT_METHOD(sayBase64:(NSString *)text
                       seed:(double)seed
                      speed:(double)speed
                    resolve:(RCTPromiseResolveBlock)resolve
                     reject:(RCTPromiseRejectBlock)reject) {
    dispatch_async(_workerQueue, ^{
        NSError *err = nil;
        NSData *data = [KantiNativeBridge sayPcmData:text seed:(uint32_t)seed speed:(float)speed error:&err];
        if (!data) {
            reject(@"SYNTHESIS_FAILED", err.localizedDescription ?: @"Synthesis failed", err);
            return;
        }
        resolve([data base64EncodedStringWithOptions:0]);
    });
}

RCT_EXPORT_METHOD(streamBase64:(NSString *)text
                          seed:(double)seed
                         speed:(double)speed
                       resolve:(RCTPromiseResolveBlock)resolve
                        reject:(RCTPromiseRejectBlock)reject) {
    dispatch_async(_workerQueue, ^{
        NSError *err = nil;
        NSInteger total = [KantiNativeBridge streamPcm:text
                                                  seed:(uint32_t)seed
                                                 speed:(float)speed
                                               onChunk:^(NSData *chunk) {
            if (self->_hasListeners) {
                [self sendEventWithName:@"onKantiChunk"
                                   body:@{@"pcmBase64": [chunk base64EncodedStringWithOptions:0]}];
            }
        }
                                                 error:&err];
        if (total <= 0) {
            reject(@"SYNTHESIS_FAILED", err.localizedDescription ?: @"Synthesis failed", err);
            return;
        }
        resolve(@(total));
    });
}

RCT_EXPORT_METHOD(speak:(NSString *)text
                   seed:(double)seed
                  speed:(double)speed
                resolve:(RCTPromiseResolveBlock)resolve
                 reject:(RCTPromiseRejectBlock)reject) {
    dispatch_async(_workerQueue, ^{
        NSError *err = nil;
        NSData *data = [KantiNativeBridge sayPcmData:text seed:(uint32_t)seed speed:(float)speed error:&err];
        if (!data) {
            reject(@"SYNTHESIS_FAILED", err.localizedDescription ?: @"Synthesis failed", err);
            return;
        }
        AVAudioSession *session = [AVAudioSession sharedInstance];
        [session setCategory:AVAudioSessionCategoryPlayback
                        mode:AVAudioSessionModeSpokenAudio
                     options:AVAudioSessionCategoryOptionDuckOthers
                       error:&err];
        [session setActive:YES error:&err];

        AVAudioFormat *fmt = [[AVAudioFormat alloc] initWithCommonFormat:AVAudioPCMFormatFloat32
                                                              sampleRate:24000.0
                                                                channels:1
                                                             interleaved:NO];
        NSUInteger count = data.length / sizeof(int16_t);
        AVAudioPCMBuffer *buf = [[AVAudioPCMBuffer alloc] initWithPCMFormat:fmt
                                                              frameCapacity:(AVAudioFrameCount)count];
        buf.frameLength = (AVAudioFrameCount)count;
        const int16_t *src = (const int16_t *)data.bytes;
        float *dst = buf.floatChannelData[0];
        for (NSUInteger i = 0; i < count; i++) {
            dst[i] = (float)src[i] / 32768.0f;
        }

        [self->_audioLock lock];
        self->_generation += 1;
        uint64_t myGen = self->_generation;
        if (!self->_engine) {
            self->_engine = [[AVAudioEngine alloc] init];
            self->_playerNode = [[AVAudioPlayerNode alloc] init];
            [self->_engine attachNode:self->_playerNode];
            [self->_engine connect:self->_playerNode to:self->_engine.mainMixerNode format:fmt];
        }
        AVAudioEngine *eng = self->_engine;
        AVAudioPlayerNode *node = self->_playerNode;
        [node stop];
        [node reset];
        if (!eng.isRunning) {
            if (![eng startAndReturnError:&err]) {
                [self->_audioLock unlock];
                [self deactivateSessionIfCurrent:myGen];
                reject(@"AUDIO_ERROR", err.localizedDescription ?: @"Audio engine failed", err);
                return;
            }
        }
        [self->_audioLock unlock];

        dispatch_semaphore_t sem = dispatch_semaphore_create(0);
        [node scheduleBuffer:buf
      completionCallbackType:AVAudioPlayerNodeCompletionDataPlayedBack
           completionHandler:^(AVAudioPlayerNodeCompletionCallbackType type) {
            (void)type;
            dispatch_semaphore_signal(sem);
        }];
        [node play];
        dispatch_semaphore_wait(sem, DISPATCH_TIME_FOREVER);
        [self deactivateSessionIfCurrent:myGen];
        resolve(nil);
    });
}

RCT_EXPORT_METHOD(stop:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject) {
    (void)reject;
    [_audioLock lock];
    _generation += 1;
    AVAudioPlayerNode *node = _playerNode;
    AVAudioEngine *eng = _engine;
    [_audioLock unlock];

    [node stop];
    [node reset];
    [eng pause];
    [[AVAudioSession sharedInstance]
        setActive:NO
      withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation
            error:nil];
    resolve(nil);
}

@end
