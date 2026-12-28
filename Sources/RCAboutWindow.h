/*
 RCAboutWindow.h
 TigerCat

 The About window: icon, name, version, credit line, Website and Donate
 buttons, and the RunCat Neo open-source note. Built in code (no nib) with
 AppKit calls that exist on Mac OS X 10.4.

 Copyright 2026 SaraPPC.
 Licensed under the Apache License, Version 2.0.
 */

#import "RCCompat.h"

@interface RCAboutWindow : NSObject {
    NSWindow *window;
}

- (void)show;

- (void)openWebsite:(id)sender;
- (void)openDonate:(id)sender;
- (void)openSourceRepository:(id)sender;

@end
