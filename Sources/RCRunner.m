/*
 RCRunner.m
 TigerCat

 Copyright 2026 Kyome22 (Takuto Nakamura) and SaraPPC.

 Changes: rewritten for TigerCat in Objective-C 1.0 / AppKit for Mac OS X 10.4
 and later, based on RunCat Neo's Runner.swift, RunnerKind.swift, FrameOrder.swift and RunnerService.swift. 2026.

 Licensed under the Apache License, Version 2.0.
 */

#import "RCRunner.h"
#import "RCImage.h"

/* FrameOrder presets from RunCat Neo. A count of -1 ends the list. */
static const int kSwingOrder[]     = { 0, 1, 2, 3, 4, 3, 2, 1, -1 };
static const int kPendulumOrder[]  = { 0, 1, 2, 1, 0, 3, 4, 3, -1 };
static const int kPartyHornOrder[] = { 0, 1, 2, 3, 4, 4, 3, 2, 1, -1 };

typedef struct {
    const char *identifier;
    const char *nameKey;     /* key in RunnerNames.strings */
    const char *englishName;
    int numberOfResources;
    const int *order; /* NULL means ascending */
} RCBuiltInRunnerSpec;

static const RCBuiltInRunnerSpec kBuiltInRunners[] = {
    { "cat",           "cat",          "Cat",             5,  NULL },
    { "dog",           "dog",          "Dog",             5,  NULL },
    { "slime",         "slime",        "Slime",           5,  kPartyHornOrder },
    { "drop",          "drop",         "Drop",            5,  NULL },
    { "coffee",        "coffee",       "Coffee",          10, NULL },
    { "newton-cradle", "newtonCradle", "Newton's Cradle", 5,  kPendulumOrder },
    { "engine",        "engine",       "Engine",          10, NULL },
    { "mochi",         "mochi",        "Mochi",           5,  kSwingOrder },
};

@interface RCRunner (Private)
- (id)initWithIdentifier:(NSString *)anIdentifier
             displayName:(NSString *)aName
              framePaths:(NSArray *)paths
              frameOrder:(NSArray *)order
              isTemplate:(BOOL)templateFlag
                isCustom:(BOOL)customFlag;
+ (NSArray *)pngFilesInDirectory:(NSString *)directory;
+ (BOOL)metadataMarksColorRunner:(NSString *)metadataPath;
@end

static RCSortResult RCCompareFileNames(id a, id b, void *context)
{
    return (RCSortResult)[[a lastPathComponent] compare:[b lastPathComponent]
                                       options:(NSCaseInsensitiveSearch | NSNumericSearch)];
}

static RCSortResult RCCompareRunnerNames(id a, id b, void *context)
{
    return (RCSortResult)[[a displayName] compare:[b displayName]
                                 options:(NSCaseInsensitiveSearch | NSNumericSearch)];
}

@implementation RCRunner

+ (NSArray *)builtInRunners
{
    NSMutableArray *runners = [NSMutableArray array];
    NSString *runnersDirectory = [[[NSBundle mainBundle] resourcePath]
                                  stringByAppendingPathComponent:@"Runners"];
    unsigned int i;

    for (i = 0; i < sizeof(kBuiltInRunners) / sizeof(kBuiltInRunners[0]); i++) {
        const RCBuiltInRunnerSpec *spec = &kBuiltInRunners[i];
        NSString *identifier = [NSString stringWithUTF8String:spec->identifier];
        NSString *nameKey = [NSString stringWithUTF8String:spec->nameKey];
        NSString *englishName = [NSString stringWithUTF8String:spec->englishName];
        NSMutableArray *paths = [NSMutableArray array];
        NSMutableArray *order = [NSMutableArray array];
        RCRunner *runner;
        int n;

        for (n = 0; n < spec->numberOfResources; n++) {
            NSString *fileName = [NSString stringWithFormat:@"%@-frame-%d.png", identifier, n];
            [paths addObject:[runnersDirectory stringByAppendingPathComponent:fileName]];
        }
        if (spec->order == NULL) {
            for (n = 0; n < spec->numberOfResources; n++) {
                [order addObject:[NSNumber numberWithInt:n]];
            }
        } else {
            for (n = 0; spec->order[n] >= 0; n++) {
                [order addObject:[NSNumber numberWithInt:spec->order[n]]];
            }
        }

        runner = [[RCRunner alloc] initWithIdentifier:identifier
                                          displayName:RCRunnerName(nameKey, englishName)
                                           framePaths:paths
                                           frameOrder:order
                                           isTemplate:YES
                                             isCustom:NO];
        [runners addObject:runner];
        [runner release];
    }
    return runners;
}

+ (NSString *)customRunnersDirectory
{
    NSArray *dirs = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory,
                                                        NSUserDomainMask, YES);
    NSString *base = ([dirs count] > 0)
        ? [dirs objectAtIndex:0]
        : [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support"];
    return [[base stringByAppendingPathComponent:@"TigerCat"]
            stringByAppendingPathComponent:@"Runners"];
}

+ (NSArray *)customRunners
{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *root = [self customRunnersDirectory];
    NSArray *entries = [fm directoryContentsAtPath:root];
    NSMutableArray *runners = [NSMutableArray array];
    unsigned int i;

    for (i = 0; i < [entries count]; i++) {
        NSString *name = [entries objectAtIndex:i];
        NSString *folder = [root stringByAppendingPathComponent:name];
        NSString *framesFolder = [folder stringByAppendingPathComponent:@"frames"];
        NSArray *paths;
        NSMutableArray *order;
        BOOL isDirectory = NO;
        BOOL colorRunner;
        RCRunner *runner;
        unsigned int n;

        if ([name hasPrefix:@"."]) {
            continue;
        }
        if (![fm fileExistsAtPath:folder isDirectory:&isDirectory] || !isDirectory) {
            continue;
        }
        paths = [self pngFilesInDirectory:framesFolder];
        if ([paths count] == 0) {
            paths = [self pngFilesInDirectory:folder];
        }
        if ([paths count] == 0) {
            continue;
        }
        order = [NSMutableArray array];
        for (n = 0; n < [paths count]; n++) {
            [order addObject:[NSNumber numberWithInt:(int)n]];
        }
        colorRunner = [self metadataMarksColorRunner:
                       [folder stringByAppendingPathComponent:@"metadata.json"]];

        runner = [[RCRunner alloc] initWithIdentifier:[@"custom:" stringByAppendingString:name]
                                          displayName:name
                                           framePaths:paths
                                           frameOrder:order
                                           isTemplate:!colorRunner
                                             isCustom:YES];
        [runners addObject:runner];
        [runner release];
    }
    [runners sortUsingFunction:RCCompareRunnerNames context:NULL];
    return runners;
}

+ (NSArray *)pngFilesInDirectory:(NSString *)directory
{
    NSArray *entries = [[NSFileManager defaultManager] directoryContentsAtPath:directory];
    NSMutableArray *paths = [NSMutableArray array];
    unsigned int i;

    for (i = 0; i < [entries count]; i++) {
        NSString *name = [entries objectAtIndex:i];
        if (![name hasPrefix:@"."] && [[[name pathExtension] lowercaseString] isEqualToString:@"png"]) {
            [paths addObject:[directory stringByAppendingPathComponent:name]];
        }
    }
    [paths sortUsingFunction:RCCompareFileNames context:NULL];
    return paths;
}

/* Tiger has no JSON parser, and all we need is the rendering mode, so look
   for  "type" : "color"  in the text. */
+ (BOOL)metadataMarksColorRunner:(NSString *)metadataPath
{
    NSData *data = [NSData dataWithContentsOfFile:metadataPath];
    NSString *text;
    NSString *compact;
    NSMutableString *buffer;

    if (data == nil) {
        return NO;
    }
    text = [[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] autorelease];
    if (text == nil) {
        return NO;
    }
    buffer = [NSMutableString stringWithString:text];
    [buffer replaceOccurrencesOfString:@" " withString:@"" options:0 range:NSMakeRange(0, [buffer length])];
    [buffer replaceOccurrencesOfString:@"\t" withString:@"" options:0 range:NSMakeRange(0, [buffer length])];
    [buffer replaceOccurrencesOfString:@"\n" withString:@"" options:0 range:NSMakeRange(0, [buffer length])];
    [buffer replaceOccurrencesOfString:@"\r" withString:@"" options:0 range:NSMakeRange(0, [buffer length])];
    compact = buffer;
    return [compact rangeOfString:@"\"type\":\"color\""].location != NSNotFound;
}

- (id)initWithIdentifier:(NSString *)anIdentifier
             displayName:(NSString *)aName
              framePaths:(NSArray *)paths
              frameOrder:(NSArray *)order
              isTemplate:(BOOL)templateFlag
                isCustom:(BOOL)customFlag
{
    self = [super init];
    if (self != nil) {
        identifier = [anIdentifier copy];
        displayName = [aName copy];
        framePaths = [paths copy];
        frameOrder = [order copy];
        isTemplate = templateFlag;
        isCustom = customFlag;
    }
    return self;
}

- (void)dealloc
{
    [identifier release];
    [displayName release];
    [framePaths release];
    [frameOrder release];
    [super dealloc];
}

- (NSString *)identifier { return identifier; }
- (NSString *)displayName { return displayName; }
- (BOOL)isTemplate { return isTemplate; }
- (BOOL)isCustom { return isCustom; }

- (NSArray *)frameImagesFlipped:(BOOL)flipped tint:(NSColor *)tint
{
    NSMutableArray *rendered = [NSMutableArray arrayWithCapacity:[framePaths count]];
    NSMutableArray *frames = [NSMutableArray arrayWithCapacity:[frameOrder count]];
    unsigned int i;

    for (i = 0; i < [framePaths count]; i++) {
        NSImageRep *rep = [NSImageRep imageRepWithContentsOfFile:[framePaths objectAtIndex:i]];
        NSImage *image = RCRenderFrame(rep, flipped, tint, 18.0f);
        if (image == nil) {
            return [NSArray array];
        }
        [rendered addObject:image];
    }
    for (i = 0; i < [frameOrder count]; i++) {
        int index = [[frameOrder objectAtIndex:i] intValue];
        if (index >= 0 && index < (int)[rendered count]) {
            [frames addObject:[rendered objectAtIndex:index]];
        }
    }
    return frames;
}

- (NSImage *)thumbnailWithHeight:(float)height
{
    NSImageRep *rep;
    NSImage *image;

    if ([framePaths count] == 0) {
        return nil;
    }
    rep = [NSImageRep imageRepWithContentsOfFile:[framePaths objectAtIndex:0]];
    image = RCRenderFrame(rep, NO, nil, height);
    RCSetTemplate(image, isTemplate);
    return image;
}

@end
