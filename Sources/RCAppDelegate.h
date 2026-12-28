/*
 RCAppDelegate.h
 TigerCat

 The menu bar runner. Replaces RunCat Neo's RunnerBar store, RunnerBarView,
 RunnerLayer and DashboardMenu with one AppKit controller that works on
 Mac OS X 10.4 and later.

 Copyright 2026 Kyome22 (Takuto Nakamura) and SaraPPC.

 Changes: rewritten for TigerCat in Objective-C 1.0 / AppKit for Mac OS X 10.4
 and later, based on RunCat Neo's RunnerBar.swift, RunnerBarView.swift, RunnerLayer.swift and MenuView.swift. 2026.

 Licensed under the Apache License, Version 2.0.
 */

#import "RCCompat.h"

@class RCAboutWindow;
@class RCRunner;
@class RCSystemMonitor;

@interface RCAppDelegate : NSObject RC_APP_DELEGATE_PROTOCOLS {
    NSStatusItem *statusItem;
    RCSystemMonitor *monitor;

    NSArray *builtInRunners;
    NSArray *customRunners;
    RCRunner *currentRunner;

    NSArray *frames;
    NSArray *alternateFrames;
    unsigned int frameIndex;
    NSTimer *animationTimer;
    NSTimer *sampleTimer;
    double frameInterval;

    NSMenu *menu;
    NSMenuItem *cpuItem;
    NSMenuItem *memoryItem;
    NSMenu *runnerMenu;
    NSMenu *intervalMenu;
    NSMenuItem *flipItem;
    NSMenuItem *slowDownItem;
    NSMenuItem *showCPUItem;
    NSMenuItem *loginItem;

    RCAboutWindow *aboutWindow;
}

- (void)selectRunner:(id)sender;
- (void)toggleFlip:(id)sender;
- (void)toggleSlowDown:(id)sender;
- (void)toggleShowCPU:(id)sender;
- (void)selectUpdateInterval:(id)sender;
- (void)toggleLaunchAtLogin:(id)sender;
- (void)openCustomRunnersFolder:(id)sender;
- (void)reloadCustomRunners:(id)sender;
- (void)openActivityMonitor:(id)sender;
- (void)showAbout:(id)sender;

@end
