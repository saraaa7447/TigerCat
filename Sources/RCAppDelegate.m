/*
 RCAppDelegate.m
 TigerCat

 Copyright 2026 Kyome22 (Takuto Nakamura) and SaraPPC.

 Changes: rewritten for TigerCat in Objective-C 1.0 / AppKit for Mac OS X 10.4
 and later, based on RunCat Neo's RunnerBar.swift, RunnerBarView.swift, RunnerLayer.swift and MenuView.swift. 2026.

 Licensed under the Apache License, Version 2.0.
 */

#import "RCAppDelegate.h"
#import "RCAboutWindow.h"
#import "RCImage.h"
#import "RCLoginItem.h"
#import "RCRunner.h"
#import "RCSystemMonitor.h"
#include <math.h>

/* User defaults keys, named as in RunCat Neo where the setting exists there. */
static NSString *const kRunnerIDKey = @"runnerID";
static NSString *const kSpeedDecreasesUnderLoadKey = @"speedDecreasesUnderLoad";
static NSString *const kIsFlippedHorizontallyKey = @"isFlippedHorizontally";
static NSString *const kUpdateIntervalKey = @"updateInterval";
static NSString *const kShowsCPUUsageKey = @"showsCPUUsageInMenuBar";

static const int kUpdateIntervals[] = { 3, 5, 10 };
static const int kDefaultUpdateInterval = 5;

@interface RCAppDelegate (Private)
- (void)buildMenu;
- (void)rebuildRunnerMenu;
- (void)refreshCheckmarks;
- (void)applyRunner:(RCRunner *)runner;
- (RCRunner *)runnerWithIdentifier:(NSString *)identifier;
- (void)startSampling;
- (void)sampleMetrics:(NSTimer *)timer;
- (void)setFrameInterval:(double)interval;
- (void)advanceFrame:(NSTimer *)timer;
- (void)showCurrentFrame;
- (void)updateMetricsDisplay;
- (int)updateInterval;
- (NSString *)appName;
@end

static NSTimer *RCScheduleTimer(double interval, id target, SEL selector)
{
    NSTimer *timer = [NSTimer timerWithTimeInterval:interval
                                             target:target
                                           selector:selector
                                           userInfo:nil
                                            repeats:YES];
    NSRunLoop *runLoop = [NSRunLoop currentRunLoop];
    /* Keep the runner going while the menu is open (event tracking) and
       while the About panel is up. NSRunLoopCommonModes is 10.5+. */
    [runLoop addTimer:timer forMode:NSDefaultRunLoopMode];
    [runLoop addTimer:timer forMode:NSEventTrackingRunLoopMode];
    [runLoop addTimer:timer forMode:NSModalPanelRunLoopMode];
    return timer;
}

static NSMenuItem *RCAddItem(NSMenu *menu, NSString *title, SEL action, id target)
{
    NSMenuItem *item = [menu addItemWithTitle:title action:action keyEquivalent:@""];
    [item setTarget:target];
    return item;
}

@implementation RCAppDelegate

- (id)init
{
    self = [super init];
    if (self != nil) {
        NSDictionary *defaults = [NSDictionary dictionaryWithObjectsAndKeys:
                                  @"cat", kRunnerIDKey,
                                  [NSNumber numberWithBool:NO], kSpeedDecreasesUnderLoadKey,
                                  [NSNumber numberWithBool:NO], kIsFlippedHorizontallyKey,
                                  [NSNumber numberWithInt:kDefaultUpdateInterval], kUpdateIntervalKey,
                                  [NSNumber numberWithBool:NO], kShowsCPUUsageKey,
                                  nil];
        [[NSUserDefaults standardUserDefaults] registerDefaults:defaults];
        frameInterval = 0.5;
    }
    return self;
}

- (void)dealloc
{
    [animationTimer invalidate];
    [sampleTimer invalidate];
    [[NSStatusBar systemStatusBar] removeStatusItem:statusItem];
    [statusItem release];
    [monitor release];
    [builtInRunners release];
    [customRunners release];
    [currentRunner release];
    [frames release];
    [alternateFrames release];
    [menu release];
    [aboutWindow release];
    [super dealloc];
}

#pragma mark - Lifecycle

- (void)applicationDidFinishLaunching:(NSNotification *)notification
{
    NSString *runnerID;
    RCRunner *runner;

    monitor = [[RCSystemMonitor alloc] init];
    builtInRunners = [[RCRunner builtInRunners] retain];
    customRunners = [[RCRunner customRunners] retain];

    statusItem = [[[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength] retain];
    [statusItem setHighlightMode:YES];
    [statusItem setToolTip:[self appName]];

    [self buildMenu];
    [statusItem setMenu:menu];

    runnerID = [[NSUserDefaults standardUserDefaults] stringForKey:kRunnerIDKey];
    runner = [self runnerWithIdentifier:runnerID];
    if (runner == nil) {
        runner = [builtInRunners objectAtIndex:0];
    }
    [self applyRunner:runner];

    [self setFrameInterval:0.5];
    [self startSampling];
    [self updateMetricsDisplay];
    /* Get a real CPU reading soon instead of waiting a full interval. */
    [self performSelector:@selector(sampleMetrics:) withObject:nil afterDelay:1.0];
}

- (NSString *)appName
{
    NSString *name = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleName"];
    return ([name length] > 0) ? name : [[NSProcessInfo processInfo] processName];
}

#pragma mark - Menu

- (void)buildMenu
{
    NSString *appName = [self appName];
    NSMenuItem *item;
    unsigned int i;

    menu = [[NSMenu alloc] initWithTitle:appName];
    [menu setAutoenablesItems:NO];

    cpuItem = RCAddItem(menu, @"", NULL, nil);
    [cpuItem setEnabled:NO];
    memoryItem = RCAddItem(menu, @"", NULL, nil);
    [memoryItem setEnabled:NO];
    [menu addItem:[NSMenuItem separatorItem]];

    item = RCAddItem(menu, RCLocalized(@"runner", @"Runner"), NULL, nil);
    runnerMenu = [[NSMenu alloc] initWithTitle:@""];
    [runnerMenu setAutoenablesItems:NO];
    [item setSubmenu:runnerMenu];
    [runnerMenu release];
    [self rebuildRunnerMenu];

    flipItem = RCAddItem(menu, RCLocalized(@"flipHorizontally", @"Flip horizontally"),
                         @selector(toggleFlip:), self);
    slowDownItem = RCAddItem(menu, RCLocalized(@"slowDownUnderLoad", @"Slow down under load"),
                             @selector(toggleSlowDown:), self);
    showCPUItem = RCAddItem(menu, RCLocalized(@"showCPUUsageInMenuBar", @"Show CPU Usage in Menu Bar"),
                            @selector(toggleShowCPU:), self);

    item = RCAddItem(menu, RCLocalized(@"updateInterval", @"Update Interval"), NULL, nil);
    intervalMenu = [[NSMenu alloc] initWithTitle:@""];
    [intervalMenu setAutoenablesItems:NO];
    for (i = 0; i < sizeof(kUpdateIntervals) / sizeof(kUpdateIntervals[0]); i++) {
        NSString *format = RCLocalized(@"%lldseconds", @"%lld s");
        NSString *title = [NSString stringWithFormat:format, (long long)kUpdateIntervals[i]];
        NSMenuItem *intervalItem = RCAddItem(intervalMenu, title, @selector(selectUpdateInterval:), self);
        [intervalItem setTag:kUpdateIntervals[i]];
    }
    [item setSubmenu:intervalMenu];
    [intervalMenu release];

    loginItem = RCAddItem(menu, RCLocalized(@"launchAtLogin", @"Launch at login"),
                          @selector(toggleLaunchAtLogin:), self);
    [menu addItem:[NSMenuItem separatorItem]];

    RCAddItem(menu, RCLocalized(@"openActivityMonitor", @"Open Activity Monitor"),
              @selector(openActivityMonitor:), self);
    [menu addItem:[NSMenuItem separatorItem]];

    RCAddItem(menu, [NSString stringWithFormat:RCLocalized(@"about%@", @"About %@"), appName],
              @selector(showAbout:), self);
    item = [menu addItemWithTitle:[NSString stringWithFormat:RCLocalized(@"quit%@", @"Quit %@"), appName]
                           action:@selector(terminate:)
                    keyEquivalent:@"q"];
    [item setTarget:NSApp];

    [self refreshCheckmarks];
}

- (void)rebuildRunnerMenu
{
    NSMenuItem *item;
    unsigned int i;

    while ([runnerMenu numberOfItems] > 0) {
        [runnerMenu removeItemAtIndex:0];
    }

    for (i = 0; i < [builtInRunners count]; i++) {
        RCRunner *runner = [builtInRunners objectAtIndex:i];
        item = RCAddItem(runnerMenu, [runner displayName], @selector(selectRunner:), self);
        [item setRepresentedObject:runner];
        [item setImage:[runner thumbnailWithHeight:16.0f]];
    }

    [runnerMenu addItem:[NSMenuItem separatorItem]];
    item = RCAddItem(runnerMenu, RCLocalized(@"customRunners", @"Custom Runners"), NULL, nil);
    [item setEnabled:NO];
    for (i = 0; i < [customRunners count]; i++) {
        RCRunner *runner = [customRunners objectAtIndex:i];
        item = RCAddItem(runnerMenu, [runner displayName], @selector(selectRunner:), self);
        [item setRepresentedObject:runner];
        [item setImage:[runner thumbnailWithHeight:16.0f]];
    }
    RCAddItem(runnerMenu, RCLocalized(@"openCustomRunnersFolder", @"Open Custom Runners Folder..."),
              @selector(openCustomRunnersFolder:), self);
    RCAddItem(runnerMenu, RCLocalized(@"reloadCustomRunners", @"Reload Custom Runners"),
              @selector(reloadCustomRunners:), self);
}

- (void)refreshCheckmarks
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    int interval = [self updateInterval];
    int i;

    for (i = 0; i < [runnerMenu numberOfItems]; i++) {
        NSMenuItem *item = [runnerMenu itemAtIndex:i];
        id runner = [item representedObject];
        if (runner != nil) {
            BOOL selected = [[runner identifier] isEqualToString:[currentRunner identifier]];
            [item setState:selected ? NSOnState : NSOffState];
        }
    }
    for (i = 0; i < [intervalMenu numberOfItems]; i++) {
        NSMenuItem *item = [intervalMenu itemAtIndex:i];
        [item setState:([item tag] == interval) ? NSOnState : NSOffState];
    }
    [flipItem setState:[defaults boolForKey:kIsFlippedHorizontallyKey] ? NSOnState : NSOffState];
    [slowDownItem setState:[defaults boolForKey:kSpeedDecreasesUnderLoadKey] ? NSOnState : NSOffState];
    [showCPUItem setState:[defaults boolForKey:kShowsCPUUsageKey] ? NSOnState : NSOffState];
    [loginItem setState:RCLoginItemIsEnabled() ? NSOnState : NSOffState];
}

#pragma mark - Runner

- (RCRunner *)runnerWithIdentifier:(NSString *)identifier
{
    unsigned int i;
    if (identifier == nil) {
        return nil;
    }
    for (i = 0; i < [builtInRunners count]; i++) {
        RCRunner *runner = [builtInRunners objectAtIndex:i];
        if ([[runner identifier] isEqualToString:identifier]) return runner;
    }
    for (i = 0; i < [customRunners count]; i++) {
        RCRunner *runner = [customRunners objectAtIndex:i];
        if ([[runner identifier] isEqualToString:identifier]) return runner;
    }
    return nil;
}

- (void)applyRunner:(RCRunner *)runner
{
    BOOL flipped = [[NSUserDefaults standardUserDefaults] boolForKey:kIsFlippedHorizontallyKey];
    NSArray *newFrames = [runner frameImagesFlipped:flipped tint:nil];
    NSArray *newAlternates = nil;
    unsigned int i;

    if ([newFrames count] == 0 && runner != [builtInRunners objectAtIndex:0]) {
        /* Broken custom runner: fall back to the cat, as RunCat Neo does. */
        [self applyRunner:[builtInRunners objectAtIndex:0]];
        return;
    }

    if ([runner isTemplate]) {
        if (RCSupportsTemplateImages()) {
            for (i = 0; i < [newFrames count]; i++) {
                RCSetTemplate([newFrames objectAtIndex:i], YES);
            }
        } else {
            /* Tiger has no template images: provide white frames for the
               highlighted (menu open) state ourselves. */
            newAlternates = [runner frameImagesFlipped:flipped tint:[NSColor whiteColor]];
        }
    }

    [runner retain];
    [currentRunner release];
    currentRunner = runner;
    [newFrames retain];
    [frames release];
    frames = newFrames;
    [newAlternates retain];
    [alternateFrames release];
    alternateFrames = newAlternates;
    frameIndex = 0;

    [[NSUserDefaults standardUserDefaults] setObject:[runner identifier] forKey:kRunnerIDKey];
    [self showCurrentFrame];
    [self refreshCheckmarks];
}

- (void)showCurrentFrame
{
    unsigned int count = [frames count];
    if (count == 0) {
        return;
    }
    if (frameIndex >= count) {
        frameIndex = 0;
    }
    [statusItem setImage:[frames objectAtIndex:frameIndex]];
    if (alternateFrames != nil && frameIndex < [alternateFrames count]) {
        [statusItem setAlternateImage:[alternateFrames objectAtIndex:frameIndex]];
    } else {
        [statusItem setAlternateImage:nil];
    }
}

- (void)advanceFrame:(NSTimer *)timer
{
    unsigned int count = [frames count];
    if (count == 0) {
        return;
    }
    frameIndex = (frameIndex + 1) % count;
    [self showCurrentFrame];
}

- (void)setFrameInterval:(double)interval
{
    /* Only reschedule when the speed changed noticeably; rescheduling resets
       the phase of the animation. */
    if (animationTimer != nil && fabs(interval - frameInterval) < 0.001) {
        return;
    }
    frameInterval = interval;
    [animationTimer invalidate];
    animationTimer = RCScheduleTimer(frameInterval, self, @selector(advanceFrame:));
}

#pragma mark - Metrics

- (int)updateInterval
{
    int value = (int)[[NSUserDefaults standardUserDefaults] integerForKey:kUpdateIntervalKey];
    unsigned int i;
    for (i = 0; i < sizeof(kUpdateIntervals) / sizeof(kUpdateIntervals[0]); i++) {
        if (kUpdateIntervals[i] == value) return value;
    }
    return kDefaultUpdateInterval;
}

- (void)startSampling
{
    [sampleTimer invalidate];
    sampleTimer = RCScheduleTimer((double)[self updateInterval], self, @selector(sampleMetrics:));
}

- (void)sampleMetrics:(NSTimer *)timer
{
    double cpuValue;
    double speed;

    [monitor sample];

    /* Same mapping as RunCat Neo's RunnerService.updateRunnerSpeed: speed is
       1x-20x of the base rate of one frame every 0.5 s. */
    cpuValue = [monitor cpuPercentage] / 5.0;
    if (cpuValue < 1.0) cpuValue = 1.0;
    if (cpuValue > 20.0) cpuValue = 20.0;
    if ([[NSUserDefaults standardUserDefaults] boolForKey:kSpeedDecreasesUnderLoadKey]) {
        speed = 0.5 * (21.0 - cpuValue);
    } else {
        speed = cpuValue;
    }
    [self setFrameInterval:0.5 / speed];
    [self updateMetricsDisplay];
}

- (void)updateMetricsDisplay
{
    NSString *cpuLabel = RCLocalized(@"cpuUsage", @"CPU Usage");
    NSString *memoryLabel = RCLocalized(@"memoryUsage", @"Memory Usage");
    double cpu = [monitor cpuPercentage];

    [cpuItem setTitle:[NSString stringWithFormat:@"%@: %.1f%%", cpuLabel, cpu]];
    [memoryItem setTitle:[NSString stringWithFormat:@"%@: %.1f%%", memoryLabel,
                          [monitor memoryPercentage]]];

    if ([[NSUserDefaults standardUserDefaults] boolForKey:kShowsCPUUsageKey]) {
        [statusItem setTitle:[NSString stringWithFormat:@"%d%%", (int)(cpu + 0.5)]];
    } else {
        [statusItem setTitle:@""];
    }
}

#pragma mark - Actions

- (void)selectRunner:(id)sender
{
    RCRunner *runner = [sender representedObject];
    if (runner != nil) {
        [self applyRunner:runner];
    }
}

- (void)toggleFlip:(id)sender
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:![defaults boolForKey:kIsFlippedHorizontallyKey] forKey:kIsFlippedHorizontallyKey];
    [self applyRunner:currentRunner];
}

- (void)toggleSlowDown:(id)sender
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:![defaults boolForKey:kSpeedDecreasesUnderLoadKey] forKey:kSpeedDecreasesUnderLoadKey];
    [self refreshCheckmarks];
    [self sampleMetrics:nil];
}

- (void)toggleShowCPU:(id)sender
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:![defaults boolForKey:kShowsCPUUsageKey] forKey:kShowsCPUUsageKey];
    [self refreshCheckmarks];
    [self updateMetricsDisplay];
}

- (void)selectUpdateInterval:(id)sender
{
    [[NSUserDefaults standardUserDefaults] setInteger:[sender tag] forKey:kUpdateIntervalKey];
    [self refreshCheckmarks];
    [self startSampling];
}

- (void)toggleLaunchAtLogin:(id)sender
{
    RCLoginItemSetEnabled(!RCLoginItemIsEnabled());
    [self refreshCheckmarks];
}

- (void)openCustomRunnersFolder:(id)sender
{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *folder = [RCRunner customRunnersDirectory];
    NSString *parent = [folder stringByDeletingLastPathComponent];

    /* -createDirectoryAtPath:attributes: is not recursive; make both levels. */
    if (![fm fileExistsAtPath:parent]) {
        [fm createDirectoryAtPath:parent attributes:[NSDictionary dictionary]];
    }
    if (![fm fileExistsAtPath:folder]) {
        [fm createDirectoryAtPath:folder attributes:[NSDictionary dictionary]];
    }
    [[NSWorkspace sharedWorkspace] openFile:folder];
}

- (void)reloadCustomRunners:(id)sender
{
    RCRunner *runner;
    NSString *currentID = [[[currentRunner identifier] retain] autorelease];

    [customRunners release];
    customRunners = [[RCRunner customRunners] retain];
    [self rebuildRunnerMenu];

    runner = [self runnerWithIdentifier:currentID];
    [self applyRunner:(runner != nil) ? runner : [builtInRunners objectAtIndex:0]];
}

- (void)openActivityMonitor:(id)sender
{
    [[NSWorkspace sharedWorkspace] launchApplication:@"Activity Monitor"];
}

- (void)showAbout:(id)sender
{
    if (aboutWindow == nil) {
        aboutWindow = [[RCAboutWindow alloc] init];
    }
    [aboutWindow show];
}

@end
