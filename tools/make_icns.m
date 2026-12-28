/*
 make_icns.m
 TigerCat build tool (runs on a current Mac, not on Tiger).

 Converts the TigerCat artwork (artwork/tigercat.png) into an .icns that
 Mac OS X 10.4 can read: the classic RLE 'is32'/'il32'/'ih32'/'it32' images
 with 8-bit masks, plus PNG 'ic08'/'ic09'/'ic10' entries that 10.5+ uses for
 large sizes. Non-square artwork is centered on a transparent square.
 Optionally also writes a plain 128x128 PNG used by the About window.

 Build & run (from the project folder):
   clang -fobjc-arc -framework Cocoa tools/make_icns.m -o /tmp/make_icns
   /tmp/make_icns artwork/tigercat.png Resources/TigerCat.icns Resources/AboutIcon.png

 The generated TigerCat.icns is checked in, so building the app does not need
 this tool.

 Copyright 2026 SaraPPC.
 Licensed under the Apache License, Version 2.0.
 */

#import <Cocoa/Cocoa.h>

static NSBitmapImageRep *RenderIcon(NSImage *art, int size)
{
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc]
        initWithBitmapDataPlanes:NULL pixelsWide:size pixelsHigh:size bitsPerSample:8
                 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace
                     bytesPerRow:size * 4 bitsPerPixel:32];
    memset(rep.bitmapData, 0, (size_t)size * size * 4);
    NSGraphicsContext *ctx = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = ctx;
    ctx.imageInterpolation = NSImageInterpolationHigh;

    // Fit the artwork, keeping its aspect ratio, centered on a transparent
    // square with a small margin.
    CGFloat margin = size * 0.03;
    CGFloat box = size - 2 * margin;
    NSSize artSize = art.size;
    CGFloat scale = MIN(box / artSize.width, box / artSize.height);
    CGFloat w = artSize.width * scale, h = artSize.height * scale;
    NSRect target = NSMakeRect((size - w) / 2, (size - h) / 2, w, h);
    [art drawInRect:target fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1];

    [ctx flushGraphics];
    [NSGraphicsContext restoreGraphicsState];
    return rep;
}

// Apple icns RLE: control < 0x80 => n+1 literal bytes; >= 0x80 => run of n-0x80+3.
static void AppendRLE(NSMutableData *out, const uint8_t *src, size_t len)
{
    size_t i = 0;
    while (i < len) {
        size_t run = 1;
        while (i + run < len && run < 130 && src[i + run] == src[i]) run++;
        if (run >= 3) {
            uint8_t ctl = (uint8_t)(0x80 + run - 3);
            [out appendBytes:&ctl length:1];
            [out appendBytes:&src[i] length:1];
            i += run;
            continue;
        }
        size_t start = i, lit = 0;
        while (i < len && lit < 128) {
            if (i + 2 < len && src[i] == src[i + 1] && src[i] == src[i + 2]) break;
            i++; lit++;
        }
        uint8_t ctl = (uint8_t)(lit - 1);
        [out appendBytes:&ctl length:1];
        [out appendBytes:&src[start] length:lit];
    }
}

static void AppendChunk(NSMutableData *icns, const char *type, NSData *payload)
{
    uint32_t length = CFSwapInt32HostToBig((uint32_t)payload.length + 8);
    [icns appendBytes:type length:4];
    [icns appendBytes:&length length:4];
    [icns appendData:payload];
}

static void AppendClassic(NSMutableData *icns, NSBitmapImageRep *rep, const char *imageType,
                          const char *maskType, BOOL zeroPrefix)
{
    int n = (int)rep.pixelsWide * (int)rep.pixelsHigh;
    const uint8_t *px = rep.bitmapData;
    NSMutableData *r = [NSMutableData dataWithLength:n], *g = [NSMutableData dataWithLength:n],
                  *b = [NSMutableData dataWithLength:n], *a = [NSMutableData dataWithLength:n];
    uint8_t *rp = r.mutableBytes, *gp = g.mutableBytes, *bp = b.mutableBytes, *ap = a.mutableBytes;
    for (int i = 0; i < n; i++) {
        uint8_t alpha = px[i * 4 + 3];
        // Un-premultiply: classic icns stores straight color plus a mask.
        rp[i] = alpha ? (uint8_t)MIN(255, px[i * 4 + 0] * 255 / alpha) : 0;
        gp[i] = alpha ? (uint8_t)MIN(255, px[i * 4 + 1] * 255 / alpha) : 0;
        bp[i] = alpha ? (uint8_t)MIN(255, px[i * 4 + 2] * 255 / alpha) : 0;
        ap[i] = alpha;
    }
    NSMutableData *image = [NSMutableData data];
    if (zeroPrefix) {
        uint32_t zero = 0;
        [image appendBytes:&zero length:4];
    }
    AppendRLE(image, rp, n);
    AppendRLE(image, gp, n);
    AppendRLE(image, bp, n);
    AppendChunk(icns, imageType, image);
    AppendChunk(icns, maskType, a);
}

int main(int argc, const char *argv[])
{
    @autoreleasepool {
        if (argc != 3 && argc != 4) {
            fprintf(stderr, "usage: make_icns icon.png out.icns [about.png]\n");
            return 1;
        }
        NSImage *art = [[NSImage alloc] initWithContentsOfFile:@(argv[1])];
        if (!art) {
            fprintf(stderr, "cannot read %s\n", argv[1]);
            return 1;
        }
        NSMutableData *body = [NSMutableData data];
        AppendClassic(body, RenderIcon(art, 16), "is32", "s8mk", NO);
        AppendClassic(body, RenderIcon(art, 32), "il32", "l8mk", NO);
        AppendClassic(body, RenderIcon(art, 48), "ih32", "h8mk", NO);
        AppendClassic(body, RenderIcon(art, 128), "it32", "t8mk", YES);
        AppendChunk(body, "ic08", [RenderIcon(art, 256) representationUsingType:NSBitmapImageFileTypePNG properties:@{}]);
        AppendChunk(body, "ic09", [RenderIcon(art, 512) representationUsingType:NSBitmapImageFileTypePNG properties:@{}]);
        AppendChunk(body, "ic10", [RenderIcon(art, 1024) representationUsingType:NSBitmapImageFileTypePNG properties:@{}]);

        NSMutableData *icns = [NSMutableData data];
        AppendChunk(icns, "icns", body);
        if (![icns writeToFile:@(argv[2]) atomically:YES]) {
            fprintf(stderr, "cannot write %s\n", argv[2]);
            return 1;
        }
        // Plain 128x128 PNG for the About window. Every Mac OS X release
        // reads plain PNG files, whereas Leopard may fail on the PNG-encoded
        // large sizes inside the .icns.
        if (argc == 4) {
            NSData *png = [RenderIcon(art, 128) representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            if (![png writeToFile:@(argv[3]) atomically:YES]) {
                fprintf(stderr, "cannot write %s\n", argv[3]);
                return 1;
            }
        }
    }
    return 0;
}
