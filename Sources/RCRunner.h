/*
 RCRunner.h
 TigerCat

 Port of RunCat Neo's Runner / RunnerKind / FrameOrder.

 Built-in runners ship as PNG frames in Contents/Resources/Runners.
 Custom runners are folders inside
   ~/Library/Application Support/TigerCat/Runners/
 Each folder holds PNG frames (either directly or in a "frames" subfolder,
 the layout of an unzipped Runner Gallery archive). Frames are played in
 file-name order. A metadata.json whose "type" is "color" marks the runner
 as full-color; otherwise it is drawn as a monochrome template.

 Copyright 2026 Kyome22 (Takuto Nakamura) and SaraPPC.

 Changes: rewritten for TigerCat in Objective-C 1.0 / AppKit for Mac OS X 10.4
 and later, based on RunCat Neo's Runner.swift, RunnerKind.swift, FrameOrder.swift and RunnerService.swift. 2026.

 Licensed under the Apache License, Version 2.0.
 */

#import "RCCompat.h"

@interface RCRunner : NSObject {
    NSString *identifier;
    NSString *displayName;
    NSArray *framePaths;   /* unique frame files, NSString paths */
    NSArray *frameOrder;   /* NSNumber indexes into framePaths */
    BOOL isTemplate;
    BOOL isCustom;
}

/* The eight runners bundled with RunCat Neo, in the same order. */
+ (NSArray *)builtInRunners;

/* Folder custom runners are read from (created on demand). */
+ (NSString *)customRunnersDirectory;

/* Custom runners found in customRunnersDirectory, sorted by name. */
+ (NSArray *)customRunners;

- (NSString *)identifier;
- (NSString *)displayName;
- (BOOL)isTemplate;
- (BOOL)isCustom;

/* Animation frames in play order, 18 pt tall, ready for the menu bar. */
- (NSArray *)frameImagesFlipped:(BOOL)flipped tint:(NSColor *)tint;

/* A small first-frame preview for menus. */
- (NSImage *)thumbnailWithHeight:(float)height;

@end
