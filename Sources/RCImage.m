/*
 RCImage.m
 TigerCat

 Copyright 2026 Kyome22 (Takuto Nakamura) and SaraPPC.

 Changes: rewritten for TigerCat in Objective-C 1.0 / AppKit for Mac OS X 10.4
 and later, based on RunCat Neo's NSImage+Extension.swift. 2026.

 Licensed under the Apache License, Version 2.0.
 */

#import "RCImage.h"
#include <string.h>

BOOL RCSupportsTemplateImages(void)
{
    return [NSImage instancesRespondToSelector:@selector(setTemplate:)];
}

void RCSetTemplate(NSImage *image, BOOL isTemplate)
{
    if (image != nil && RCSupportsTemplateImages()) {
        [image setTemplate:isTemplate];
    }
}

NSImage *RCRenderFrame(NSImageRep *rep, BOOL flipped, NSColor *tint, float pointHeight)
{
    int pixelsWide;
    int pixelsHigh;
    NSBitmapImageRep *bitmap;
    NSGraphicsContext *context;
    NSRect pixelRect;
    NSSize pointSize;
    NSImage *image;
    float scale;

    if (rep == nil) {
        return nil;
    }
    pixelsWide = (int)[rep pixelsWide];
    pixelsHigh = (int)[rep pixelsHigh];
    if (pixelsWide <= 0 || pixelsHigh <= 0 || pointHeight <= 0.0f) {
        return nil;
    }

    bitmap = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                                     pixelsWide:pixelsWide
                                                     pixelsHigh:pixelsHigh
                                                  bitsPerSample:8
                                                samplesPerPixel:4
                                                       hasAlpha:YES
                                                       isPlanar:NO
                                                 colorSpaceName:NSCalibratedRGBColorSpace
                                                    bytesPerRow:0
                                                   bitsPerPixel:0];
    if (bitmap == nil) {
        return nil;
    }
    memset([bitmap bitmapData], 0, (size_t)[bitmap bytesPerRow] * (size_t)pixelsHigh);

    pixelRect = NSMakeRect(0.0f, 0.0f, (float)pixelsWide, (float)pixelsHigh);
    context = [NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap];
    [NSGraphicsContext saveGraphicsState];
    [NSGraphicsContext setCurrentContext:context];
    [context setImageInterpolation:NSImageInterpolationNone];

    if (flipped) {
        NSAffineTransform *transform = [NSAffineTransform transform];
        [transform translateXBy:(float)pixelsWide yBy:0.0f];
        [transform scaleXBy:-1.0f yBy:1.0f];
        [transform concat];
    }
    [rep drawInRect:pixelRect];

    if (tint != nil) {
        [tint set];
        NSRectFillUsingOperation(pixelRect, NSCompositeSourceIn);
    }

    [context flushGraphics];
    [NSGraphicsContext restoreGraphicsState];

    scale = (float)pixelsHigh / pointHeight;
    pointSize = NSMakeSize((float)pixelsWide / scale, pointHeight);
    [bitmap setSize:pointSize];

    image = [[NSImage alloc] initWithSize:pointSize];
    [image addRepresentation:bitmap];
    [bitmap release];
    return [image autorelease];
}
