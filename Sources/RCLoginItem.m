/*
 RCLoginItem.m
 TigerCat

 Copyright 2026 Kyome22 (Takuto Nakamura) and SaraPPC.

 Changes: rewritten for TigerCat in Objective-C 1.0 / AppKit for Mac OS X 10.4
 and later, based on RunCat Neo's LaunchAtLoginRepository.swift. 2026.

 Licensed under the Apache License, Version 2.0.
 */

#import "RCLoginItem.h"
#include <dlfcn.h>
#include <objc/objc-runtime.h>

#pragma mark - SMAppService (macOS 13+)

enum { RCSMAppServiceStatusEnabled = 1 };

static id RCMainAppService(void)
{
    static BOOL loaded = NO;
    Class serviceClass;

    if (!loaded) {
        loaded = YES;
        dlopen("/System/Library/Frameworks/ServiceManagement.framework/ServiceManagement", RTLD_LAZY);
    }
    serviceClass = NSClassFromString(@"SMAppService");
    if (serviceClass == Nil || ![serviceClass respondsToSelector:@selector(mainAppService)]) {
        return nil;
    }
    return [serviceClass performSelector:@selector(mainAppService)];
}

static BOOL RCServiceIsEnabled(id service)
{
    long status = ((long (*)(id, SEL))objc_msgSend)(service, @selector(status));
    return status == RCSMAppServiceStatusEnabled;
}

static BOOL RCServiceSetEnabled(id service, BOOL enabled)
{
    id error = nil;
    SEL selector = enabled ? @selector(registerAndReturnError:) : @selector(unregisterAndReturnError:);
    return ((BOOL (*)(id, SEL, id *))objc_msgSend)(service, selector, &error);
}

#pragma mark - LSSharedFileList (10.5 - 12)

typedef CFTypeRef (*RCLSListCreateFn)(CFAllocatorRef, CFStringRef, CFTypeRef);
typedef CFArrayRef (*RCLSListCopySnapshotFn)(CFTypeRef, UInt32 *);
typedef OSStatus (*RCLSItemResolveFn)(CFTypeRef, UInt32, CFURLRef *, FSRef *);
typedef CFTypeRef (*RCLSListInsertFn)(CFTypeRef, CFTypeRef, CFStringRef, void *, CFURLRef,
                                      CFDictionaryRef, CFArrayRef);
typedef OSStatus (*RCLSItemRemoveFn)(CFTypeRef, CFTypeRef);

typedef struct {
    RCLSListCreateFn create;
    RCLSListCopySnapshotFn copySnapshot;
    RCLSItemResolveFn resolve;
    RCLSListInsertFn insert;
    RCLSItemRemoveFn remove;
    CFStringRef *sessionLoginItems;
    CFTypeRef *itemLast;
} RCLSSharedFileListAPI;

enum {
    RCLSNoUserInteraction = 1,
    RCLSDoNotMountVolumes = 2
};

static const RCLSSharedFileListAPI *RCSharedFileListAPI(void)
{
    static RCLSSharedFileListAPI api;
    static int state = 0; /* 0 unknown, 1 available, -1 missing */

    if (state == 0) {
        api.create = (RCLSListCreateFn)dlsym(RTLD_DEFAULT, "LSSharedFileListCreate");
        api.copySnapshot = (RCLSListCopySnapshotFn)dlsym(RTLD_DEFAULT, "LSSharedFileListCopySnapshot");
        api.resolve = (RCLSItemResolveFn)dlsym(RTLD_DEFAULT, "LSSharedFileListItemResolve");
        api.insert = (RCLSListInsertFn)dlsym(RTLD_DEFAULT, "LSSharedFileListInsertItemURL");
        api.remove = (RCLSItemRemoveFn)dlsym(RTLD_DEFAULT, "LSSharedFileListItemRemove");
        api.sessionLoginItems = (CFStringRef *)dlsym(RTLD_DEFAULT, "kLSSharedFileListSessionLoginItems");
        api.itemLast = (CFTypeRef *)dlsym(RTLD_DEFAULT, "kLSSharedFileListItemLast");
        state = (api.create && api.copySnapshot && api.resolve && api.insert && api.remove
                 && api.sessionLoginItems && api.itemLast) ? 1 : -1;
    }
    return (state == 1) ? &api : NULL;
}

/* Returns the login item pointing at `path` (retained), or NULL. */
static CFTypeRef RCCopySharedFileListItem(const RCLSSharedFileListAPI *api, CFTypeRef list, NSString *path)
{
    CFArrayRef snapshot;
    CFTypeRef found = NULL;
    UInt32 seed = 0;
    CFIndex i;

    snapshot = api->copySnapshot(list, &seed);
    if (snapshot == NULL) {
        return NULL;
    }
    for (i = 0; i < CFArrayGetCount(snapshot) && found == NULL; i++) {
        CFTypeRef item = CFArrayGetValueAtIndex(snapshot, i);
        CFURLRef url = NULL;
        if (api->resolve(item, RCLSNoUserInteraction | RCLSDoNotMountVolumes, &url, NULL) == noErr
            && url != NULL) {
            NSString *itemPath = [(NSURL *)url path];
            if ([[itemPath stringByStandardizingPath] isEqualToString:path]) {
                found = CFRetain(item);
            }
        }
        if (url != NULL) {
            CFRelease(url);
        }
    }
    CFRelease(snapshot);
    return found;
}

#pragma mark - loginwindow preferences (10.4)

#define kRCLoginWindowDomain CFSTR("loginwindow")
#define kRCAutoLaunchKey CFSTR("AutoLaunchedApplicationDictionary")

static NSArray *RCLoginWindowItems(void)
{
    CFPropertyListRef value = CFPreferencesCopyValue(kRCAutoLaunchKey, kRCLoginWindowDomain,
                                                     kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    NSArray *items = nil;
    if (value != NULL) {
        if (CFGetTypeID(value) == CFArrayGetTypeID()) {
            items = [[(NSArray *)value retain] autorelease];
        }
        CFRelease(value);
    }
    return (items != nil) ? items : [NSArray array];
}

static int RCLoginWindowIndexOfPath(NSArray *items, NSString *path)
{
    unsigned int i;
    for (i = 0; i < [items count]; i++) {
        id item = [items objectAtIndex:i];
        if ([item isKindOfClass:[NSDictionary class]]) {
            NSString *itemPath = [item objectForKey:@"Path"];
            if ([itemPath isKindOfClass:[NSString class]]
                && [[itemPath stringByStandardizingPath] isEqualToString:path]) {
                return (int)i;
            }
        }
    }
    return -1;
}

#pragma mark - Public

static NSString *RCAppPath(void)
{
    return [[[NSBundle mainBundle] bundlePath] stringByStandardizingPath];
}

BOOL RCLoginItemIsEnabled(void)
{
    id service = RCMainAppService();
    const RCLSSharedFileListAPI *api;
    NSString *path = RCAppPath();

    if (service != nil) {
        return RCServiceIsEnabled(service);
    }
    api = RCSharedFileListAPI();
    if (api != NULL) {
        CFTypeRef list = api->create(NULL, *api->sessionLoginItems, NULL);
        BOOL enabled = NO;
        if (list != NULL) {
            CFTypeRef item = RCCopySharedFileListItem(api, list, path);
            if (item != NULL) {
                enabled = YES;
                CFRelease(item);
            }
            CFRelease(list);
        }
        return enabled;
    }
    return RCLoginWindowIndexOfPath(RCLoginWindowItems(), path) >= 0;
}

BOOL RCLoginItemSetEnabled(BOOL enabled)
{
    id service = RCMainAppService();
    const RCLSSharedFileListAPI *api;
    NSString *path = RCAppPath();
    NSMutableArray *items;
    int index;

    if (service != nil) {
        return RCServiceSetEnabled(service, enabled);
    }

    api = RCSharedFileListAPI();
    if (api != NULL) {
        CFTypeRef list = api->create(NULL, *api->sessionLoginItems, NULL);
        CFTypeRef item;
        BOOL ok = NO;
        if (list == NULL) {
            return NO;
        }
        item = RCCopySharedFileListItem(api, list, path);
        if (enabled) {
            if (item != NULL) {
                ok = YES;
            } else {
                CFTypeRef inserted = api->insert(list, *api->itemLast, NULL, NULL,
                                                 (CFURLRef)[NSURL fileURLWithPath:path], NULL, NULL);
                if (inserted != NULL) {
                    ok = YES;
                    CFRelease(inserted);
                }
            }
        } else {
            ok = (item == NULL) || (api->remove(list, item) == noErr);
        }
        if (item != NULL) {
            CFRelease(item);
        }
        CFRelease(list);
        return ok;
    }

    items = [NSMutableArray arrayWithArray:RCLoginWindowItems()];
    index = RCLoginWindowIndexOfPath(items, path);
    if (enabled && index < 0) {
        NSDictionary *entry = [NSDictionary dictionaryWithObjectsAndKeys:
                               path, @"Path",
                               [NSNumber numberWithBool:NO], @"Hide",
                               nil];
        [items addObject:entry];
    } else if (!enabled && index >= 0) {
        [items removeObjectAtIndex:(unsigned int)index];
    } else {
        return YES;
    }
    CFPreferencesSetValue(kRCAutoLaunchKey, (CFArrayRef)items, kRCLoginWindowDomain,
                          kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    return CFPreferencesSynchronize(kRCLoginWindowDomain, kCFPreferencesCurrentUser,
                                    kCFPreferencesAnyHost) ? YES : NO;
}
