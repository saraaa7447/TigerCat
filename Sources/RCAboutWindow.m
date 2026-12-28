/*
 RCAboutWindow.m
 TigerCat

 Copyright 2026 SaraPPC.
 Licensed under the Apache License, Version 2.0.
 */

#import "RCAboutWindow.h"
#include <math.h>

static NSString *const kWebsiteURL = @"https://sarascafe.lenowo.org";
static NSString *const kDonateURL = @"https://ko-fi.com/saraaa7447/";
static NSString *const kSourceURL = @"https://github.com/runcat-dev/RunCatNeo";

static const float kWindowWidth = 320.0f;
static const float kMargin = 20.0f;
static const float kButtonGap = 12.0f;
static const float kMinButtonWidth = 96.0f;

/* A non-editable, centered, wrapping label sized to fit `width`. */
static NSTextField *RCMakeLabel(NSString *text, NSFont *font, NSColor *color, float width)
{
    NSTextField *label = [[[NSTextField alloc] initWithFrame:NSMakeRect(0.0f, 0.0f, width, 10.0f)] autorelease];
    NSSize size;

    [label setStringValue:text];
    [label setFont:font];
    [label setTextColor:color];
    [label setAlignment:NSCenterTextAlignment];
    [label setBezeled:NO];
    [label setBordered:NO];
    [label setDrawsBackground:NO];
    [label setEditable:NO];
    [label setSelectable:YES];
    [[label cell] setWraps:YES];

    size = [[label cell] cellSizeForBounds:NSMakeRect(0.0f, 0.0f, width, 10000.0f)];
    [label setFrameSize:NSMakeSize(width, (float)ceil(size.height))];
    return label;
}

static NSButton *RCMakePushButton(NSString *title, id target, SEL action)
{
    NSButton *button = [[[NSButton alloc] initWithFrame:NSMakeRect(0.0f, 0.0f, kMinButtonWidth, 32.0f)] autorelease];
    NSRect frame;

    [button setButtonType:NSMomentaryPushInButton];
    [button setBezelStyle:NSRoundedBezelStyle];
    [button setTitle:title];
    [button setTarget:target];
    [button setAction:action];
    [button sizeToFit];
    frame = [button frame];
    if (frame.size.width < kMinButtonWidth) {
        frame.size.width = kMinButtonWidth;
    }
    [button setFrame:frame];
    return button;
}

/* A borderless, blue, underlined text button that looks like a link.
   (NSColor linkColor is 10.10+, so use plain blue.) */
static NSButton *RCMakeLinkButton(NSString *title, id target, SEL action)
{
    NSButton *button = [[[NSButton alloc] initWithFrame:NSMakeRect(0.0f, 0.0f, 10.0f, 16.0f)] autorelease];
    NSDictionary *attributes = [NSDictionary dictionaryWithObjectsAndKeys:
                                [NSFont systemFontOfSize:10.0f], NSFontAttributeName,
                                [NSColor blueColor], NSForegroundColorAttributeName,
                                [NSNumber numberWithInt:1], NSUnderlineStyleAttributeName,
                                nil];
    NSAttributedString *attributed = [[[NSAttributedString alloc] initWithString:title
                                                                      attributes:attributes] autorelease];

    [button setButtonType:NSMomentaryChangeButton];
    [button setBordered:NO];
    [button setAttributedTitle:attributed];
    [button setTarget:target];
    [button setAction:action];
    [button sizeToFit];
    return button;
}

static void RCOpenURL(NSString *string)
{
    [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:string]];
}

@interface RCAboutWindow (Private)
- (void)buildWindow;
@end

@implementation RCAboutWindow

- (void)dealloc
{
    [window release];
    [super dealloc];
}

- (void)show
{
    if (window == nil) {
        [self buildWindow];
        [window center];
    }
    [NSApp activateIgnoringOtherApps:YES];
    [window makeKeyAndOrderFront:nil];
}

- (void)buildWindow
{
    NSBundle *bundle = [NSBundle mainBundle];
    NSString *name = [bundle objectForInfoDictionaryKey:@"CFBundleName"];
    NSString *shortVersion = [bundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    NSString *buildVersion = [bundle objectForInfoDictionaryKey:@"CFBundleVersion"];
    float contentWidth = kWindowWidth - 2.0f * kMargin;
    NSString *iconPath = [bundle pathForResource:@"AboutIcon" ofType:@"png"];
    NSImage *icon = nil;
    NSImageView *iconView;
    NSTextField *nameLabel;
    NSTextField *versionLabel;
    NSTextField *creditLabel;
    NSButton *websiteButton;
    NSButton *donateButton;
    NSTextField *ossLabel;
    NSButton *sourceButton;
    NSView *content;
    float rowHeight;
    float rowWidth;
    float height;
    float y;

    if (name == nil) name = [[NSProcessInfo processInfo] processName];
    if (shortVersion == nil) shortVersion = @"1.0";
    if (buildVersion == nil) buildVersion = @"1";

    /* Use a plain PNG rather than the app icon: Leopard can fail to decode
       the PNG-encoded large sizes inside the .icns and then draws nothing. */
    if (iconPath != nil) {
        icon = [[[NSImage alloc] initWithContentsOfFile:iconPath] autorelease];
    }
    if (icon == nil) {
        icon = [[[NSApp applicationIconImage] copy] autorelease];
    }

    /* Before 10.6 an NSImage does not scale to a new size unless asked to;
       without this, Tiger and Leopard draw a 64x64 crop of the big icon
       (an empty, transparent corner) instead of the whole icon. */
    [icon setScalesWhenResized:YES];
    [icon setSize:NSMakeSize(64.0f, 64.0f)];
    iconView = [[[NSImageView alloc] initWithFrame:NSMakeRect(0.0f, 0.0f, 64.0f, 64.0f)] autorelease];
    [iconView setImage:icon];
    [iconView setImageFrameStyle:NSImageFrameNone];
    [iconView setEditable:NO];

    nameLabel = RCMakeLabel(name, [NSFont boldSystemFontOfSize:14.0f],
                            [NSColor controlTextColor], contentWidth);
    versionLabel = RCMakeLabel([NSString stringWithFormat:RCLocalized(@"version%@%@", @"Version %@ (%@)"),
                                shortVersion, buildVersion],
                               [NSFont systemFontOfSize:10.0f], [NSColor disabledControlTextColor],
                               contentWidth);
    creditLabel = RCMakeLabel(RCLocalized(@"aboutPort",
                                          @"An unofficial port of RunCat Neo, by SaraPPC (sarascafe.lenowo.org) for Mac OS 10.4 and later."),
                              [NSFont systemFontOfSize:11.0f], [NSColor controlTextColor], contentWidth);
    websiteButton = RCMakePushButton(RCLocalized(@"website", @"Website"), self, @selector(openWebsite:));
    donateButton = RCMakePushButton(RCLocalized(@"donate", @"Donate"), self, @selector(openDonate:));
    ossLabel = RCMakeLabel(RCLocalized(@"oss", @"RunCat Neo is an open-source software."),
                           [NSFont systemFontOfSize:10.0f], [NSColor disabledControlTextColor],
                           contentWidth);
    sourceButton = RCMakeLinkButton(kSourceURL, self, @selector(openSourceRepository:));

    /* Give both buttons the same width so the row looks balanced. */
    rowHeight = [websiteButton frame].size.height;
    {
        float w = [websiteButton frame].size.width;
        if ([donateButton frame].size.width > w) w = [donateButton frame].size.width;
        [websiteButton setFrameSize:NSMakeSize(w, rowHeight)];
        [donateButton setFrameSize:NSMakeSize(w, rowHeight)];
        rowWidth = 2.0f * w + kButtonGap;
    }

    height = kMargin + 64.0f + 10.0f
           + [nameLabel frame].size.height + 2.0f
           + [versionLabel frame].size.height + 12.0f
           + [creditLabel frame].size.height + 12.0f
           + rowHeight + 14.0f
           + [ossLabel frame].size.height + 2.0f
           + [sourceButton frame].size.height + 18.0f;

    window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0.0f, 0.0f, kWindowWidth, height)
                                         styleMask:(NSTitledWindowMask | NSClosableWindowMask)
                                           backing:NSBackingStoreBuffered
                                             defer:NO];
    [window setReleasedWhenClosed:NO];
    [window setTitle:[NSString stringWithFormat:RCLocalized(@"about%@", @"About %@"), name]];
    content = [window contentView];

    /* Lay out from the top down (Cocoa's y axis points up). */
    y = height - kMargin - 64.0f;
    [iconView setFrameOrigin:NSMakePoint((kWindowWidth - 64.0f) / 2.0f, y)];
    y -= 10.0f + [nameLabel frame].size.height;
    [nameLabel setFrameOrigin:NSMakePoint(kMargin, y)];
    y -= 2.0f + [versionLabel frame].size.height;
    [versionLabel setFrameOrigin:NSMakePoint(kMargin, y)];
    y -= 12.0f + [creditLabel frame].size.height;
    [creditLabel setFrameOrigin:NSMakePoint(kMargin, y)];
    y -= 12.0f + rowHeight;
    [websiteButton setFrameOrigin:NSMakePoint((kWindowWidth - rowWidth) / 2.0f, y)];
    [donateButton setFrameOrigin:NSMakePoint((kWindowWidth - rowWidth) / 2.0f
                                             + [websiteButton frame].size.width + kButtonGap, y)];
    y -= 14.0f + [ossLabel frame].size.height;
    [ossLabel setFrameOrigin:NSMakePoint(kMargin, y)];
    y -= 2.0f + [sourceButton frame].size.height;
    [sourceButton setFrameOrigin:NSMakePoint((kWindowWidth - [sourceButton frame].size.width) / 2.0f, y)];

    [content addSubview:iconView];
    [content addSubview:nameLabel];
    [content addSubview:versionLabel];
    [content addSubview:creditLabel];
    [content addSubview:websiteButton];
    [content addSubview:donateButton];
    [content addSubview:ossLabel];
    [content addSubview:sourceButton];
}

- (void)openWebsite:(id)sender
{
    RCOpenURL(kWebsiteURL);
}

- (void)openDonate:(id)sender
{
    RCOpenURL(kDonateURL);
}

- (void)openSourceRepository:(id)sender
{
    RCOpenURL(kSourceURL);
}

@end
