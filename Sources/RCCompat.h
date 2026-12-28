/*
 RCCompat.h
 TigerCat

 Compatibility glue so the same sources build with the Mac OS X 10.4u SDK
 (Xcode 2.5 / gcc 4.0, PowerPC + Intel) and with current SDKs.

 Rules this code base follows so it stays buildable on Tiger:
   - Objective-C 1.0 only: no @property, no dot syntax, no fast enumeration,
     no blocks, no @autoreleasepool, no literals (@[], @{}, @()), no ARC.
   - No NSInteger / CGFloat (introduced in the 10.5 SDK): use int / float.
   - Any API newer than 10.4 is looked up at run time.

 Copyright 2026 SaraPPC.

 Changes: new file written for TigerCat (no RunCat Neo counterpart). 2026.

 Licensed under the Apache License, Version 2.0.
 */

#ifndef RC_COMPAT_H
#define RC_COMPAT_H

#import <Cocoa/Cocoa.h>

#ifndef MAC_OS_X_VERSION_10_5
#define MAC_OS_X_VERSION_10_5 1050
#endif
#ifndef MAC_OS_X_VERSION_10_6
#define MAC_OS_X_VERSION_10_6 1060
#endif

/* NSInteger first appears in the 10.5 SDK; sort functions must return it
   there and int on Tiger. */
#if MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_5
typedef NSInteger RCSortResult;
#else
typedef int RCSortResult;
#endif

/* Formal delegate protocols only exist from the 10.6 SDK on. */
#if MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_6
#define RC_APP_DELEGATE_PROTOCOLS <NSApplicationDelegate>
#else
#define RC_APP_DELEGATE_PROTOCOLS
#endif

/* -[NSImage setTemplate:] is 10.5+. Declare it for the old SDK; we only call
   it after checking respondsToSelector:. */
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
@interface NSImage (RCTemplateDeclaration)
- (void)setTemplate:(BOOL)isTemplate;
@end
#endif

/* Localized string with an English fallback for strings that only exist in
   this port. */
#define RCLocalized(key, fallback) \
    [[NSBundle mainBundle] localizedStringForKey:(key) value:(fallback) table:nil]

#define RCRunnerName(key, fallback) \
    [[NSBundle mainBundle] localizedStringForKey:(key) value:(fallback) table:@"RunnerNames"]

#endif
