/*
 RCImage.h
 TigerCat

 Image helpers. Port of RunCat Neo's NSImage+Extension (normalize, flip,
 tint), rewritten with plain AppKit drawing because Core Image filters such
 as CIPerspectiveRotate do not exist on Mac OS X 10.4.

 Copyright 2026 Kyome22 (Takuto Nakamura) and SaraPPC.

 Changes: rewritten for TigerCat in Objective-C 1.0 / AppKit for Mac OS X 10.4
 and later, based on RunCat Neo's NSImage+Extension.swift. 2026.

 Licensed under the Apache License, Version 2.0.
 */

#import "RCCompat.h"

/* Whether this system can draw template images (10.5+). */
BOOL RCSupportsTemplateImages(void);

/* Marks an image as a template image when the system supports it. */
void RCSetTemplate(NSImage *image, BOOL isTemplate);

/* Renders `rep` into a fresh RGBA bitmap, optionally mirrored and tinted,
   and returns an image whose point height is `pointHeight` while keeping the
   full pixel resolution (so the 2x runner art stays sharp on Retina Macs). */
NSImage *RCRenderFrame(NSImageRep *rep, BOOL flipped, NSColor *tint, float pointHeight);
