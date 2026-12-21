// What macOS's private WallpaperExtensionKit expects of a wallpaper extension, as of macOS 27. Apple documents none of
// it. The declarations are adapted from Phosphene, https://github.com/kageroumado/phosphene, under the MIT license in
// PHOSPHENE-LICENSE.txt.

#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#import <bsm/libbsm.h>

NS_ASSUME_NONNULL_BEGIN

/// A layer tree that another process can show.
@interface CAContext : NSObject
@property(readonly) unsigned int contextId;
@property(retain, nullable) CALayer *layer;
+ (nullable CAContext *)remoteContextWithOptions:(NSDictionary *)options;
- (void)invalidate;
@end

/// Tells which process is at the other end.
@interface NSXPCConnection (Caller)
@property(readonly) audit_token_t auditToken;
@end

typedef void (^WallpaperDone)(NSError *_Nullable);
typedef void (^WallpaperAnswer)(id _Nullable, NSError *_Nullable);

/// Every request of macOS's wallpaper agent. The agent drops an extension that lacks one of them or answers with
/// another type.
@protocol WallpaperExtensionXPCProtocol <NSObject>
- (void)acquireWithId:(nullable id)identifier request:(nullable id)request reply:(WallpaperAnswer)reply;
- (void)updateWithId:(nullable id)identifier request:(nullable id)request reply:(WallpaperDone)reply;
- (void)invalidateWithId:(nullable id)identifier reply:(WallpaperDone)reply;
- (void)snapshotWithId:(nullable id)identifier reply:(WallpaperAnswer)reply;
- (void)provideSettingsViewModelsWithContentTypes:(nullable id)types reply:(WallpaperAnswer)reply;
- (void)addChoiceRequestWithChoiceRequest:(nullable id)request
                        onBehalfOfProcess:(nullable id)process
                                    reply:(WallpaperAnswer)reply;
- (void)removeChoiceRequestWithChoiceRequest:(nullable id)request reply:(WallpaperDone)reply;
- (void)selectedChoicesDidChangeFor:(nullable id)identifier reply:(WallpaperDone)reply;
- (void)invokeContextMenuActionWithMenuItemID:(nullable id)item
                                  groupItemID:(nullable id)group
                                        reply:(WallpaperDone)reply;
- (void)isChoiceDownloadedWith:(nullable id)choice
                         reply:(void (^)(NSNumber *_Nullable, NSError *_Nullable))reply;
- (nullable id)downloadWithChoiceID:(nullable id)choice reply:(WallpaperDone)reply;
- (void)pauseDownloadFor:(nullable id)choice reply:(WallpaperDone)reply;
- (void)cancelDownloadFor:(nullable id)choice reply:(WallpaperDone)reply;
- (void)resumeDownloadFor:(nullable id)choice reply:(WallpaperDone)reply;
- (void)removeDownloadFor:(nullable id)choice reply:(WallpaperDone)reply;
- (void)migrateSelectedChoiceFor:(nullable id)choice reply:(WallpaperAnswer)reply;
- (void)migrateFrom:(nullable id)from to:(nullable id)to reply:(WallpaperDone)reply;
- (void)skipShuffledContentWithId:(nullable id)identifier reply:(WallpaperDone)reply;
- (void)canSkipShuffledContentWithId:(nullable id)identifier reply:(void (^)(BOOL, NSError *_Nullable))reply;
- (void)handleDebugRequestFor:(nullable id)request reply:(WallpaperAnswer)reply;
- (void)handleNotificationWithNamed:(nullable id)name reply:(WallpaperDone)reply;
@end

NS_ASSUME_NONNULL_END
