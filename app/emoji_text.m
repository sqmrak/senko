#import <UIKit/UIKit.h>
#import <CoreText/CoreText.h>
#import <objc/runtime.h>
#import "emoji_text.h"
#include <stdint.h>
#include <stdlib.h>
#include "text/exteria_emoji.h"
#include "src/webp/decode.h"
#import "text/exteria_font_fallback.h"

static NSString * const kSenkoEmojiName = @"SenkoEmojiName";
static NSData *gEmojiPack;
static NSCache *gEmojiImages;

typedef struct {
    CGFloat side;
} SenkoEmojiRun;

static void SenkoEmojiRunFree(void *p) { free(p); }
static CGFloat SenkoEmojiRunAscent(void *p) { return ((SenkoEmojiRun *)p)->side * 0.82f; }
static CGFloat SenkoEmojiRunDescent(void *p) { return ((SenkoEmojiRun *)p)->side * 0.18f; }
static CGFloat SenkoEmojiRunWidth(void *p) { return ((SenkoEmojiRun *)p)->side; }

static void SenkoEmojiLoadNames(void) {
    static BOOL loaded;
    if (loaded) return;
    loaded = YES;
    NSString *path = [[NSBundle mainBundle] pathForResource:@"emoji" ofType:@"pack"];
    NSData *data = path ? [NSData dataWithContentsOfMappedFile:path] : nil;
    const uint8_t *bytes = [data bytes];
    uint32_t count = 0;
    if ([data length] >= 12 && !memcmp(bytes, "EXEM", 4)) memcpy(&count, bytes + 4, 4);
    if (count == exteria_emoji_image_count && count <= ([data length] - 12) / 8)
        gEmojiPack = [data retain];
    else NSLog(@"senko: emoji pack is missing or does not match the table");
    gEmojiImages = [[NSCache alloc] init];
    [gEmojiImages setCountLimit:128];
    [gEmojiImages setTotalCostLimit:2 * 1024 * 1024];
}

static NSUInteger SenkoEmojiScalar(NSString *text, NSUInteger at, uint32_t *out) {
    unichar first = [text characterAtIndex:at];
    if (first >= 0xd800 && first <= 0xdbff && at + 1 < [text length]) {
        unichar next = [text characterAtIndex:at + 1];
        if (next >= 0xdc00 && next <= 0xdfff) {
            *out = 0x10000u + (((uint32_t)first - 0xd800u) << 10) + ((uint32_t)next - 0xdc00u);
            return 2;
        }
    }
    *out = first;
    return 1;
}

static NSString *SenkoEmojiMatch(NSString *text, NSUInteger at, NSUInteger *used) {
    uint16_t units[32];
    exteria_emoji_span span;
    NSUInteger length = MIN([text length] - at, (NSUInteger)32);
    *used = 0;
    [text getCharacters:units range:NSMakeRange(at, length)];
    if (!exteria_emoji_scan(units, length, &span, 1) || span.start) return nil;
    if (exteria_emoji_entries[span.entry].image == EXTERIA_EMOJI_NO_IMAGE) return nil;
    *used = span.length;
    return [NSString stringWithFormat:@"%u", (unsigned)span.entry];
}

static void SenkoEmojiReleasePixels(void *info, const void *data, size_t size) {
    (void)info;
    (void)size;
    free((void *)data);
}

/* the pack holds webp, which ImageIO of every supported ios lacks (it reads webp from ios 14 on). the picture is decoded to premultiplied
   bgra, the layout CoreGraphics takes without a copy, and owns its pixels from there on */
static UIImage *SenkoEmojiDecode(const uint8_t *bytes, size_t length) {
    int width = 0, height = 0;
    if (!WebPGetInfo(bytes, length, &width, &height) || width <= 0 || height <= 0 || width > 512 || height > 512) return nil;
    size_t stride = (size_t)width * 4;
    size_t size = stride * (size_t)height;
    uint8_t *pixels = malloc(size);
    if (!pixels) return nil;
    WebPDecoderConfig config;
    if (!WebPInitDecoderConfig(&config)) {
        free(pixels);
        return nil;
    }
    config.output.colorspace = MODE_bgrA;
    config.output.is_external_memory = 1;
    config.output.u.RGBA.rgba = pixels;
    config.output.u.RGBA.stride = (int)stride;
    config.output.u.RGBA.size = size;
    VP8StatusCode status = WebPDecode(bytes, length, &config);
    WebPFreeDecBuffer(&config.output);
    if (status != VP8_STATUS_OK) {
        free(pixels);
        return nil;
    }
    CGDataProviderRef provider = CGDataProviderCreateWithData(NULL, pixels, size, SenkoEmojiReleasePixels);
    if (!provider) {
        free(pixels);
        return nil;
    }
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGImageRef cgImage = CGImageCreate((size_t)width, (size_t)height, 8, 32, stride, space,
                                       kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little, provider, NULL, false, kCGRenderingIntentDefault);
    CGColorSpaceRelease(space);
    CGDataProviderRelease(provider);
    if (!cgImage) return nil;
    UIImage *image = [UIImage imageWithCGImage:cgImage];
    CGImageRelease(cgImage);
    return image;
}

static UIImage *SenkoEmojiImage(NSString *name) {
    UIImage *image = [gEmojiImages objectForKey:name];
    if (image) return image;
    NSUInteger entry = (NSUInteger)[name integerValue];
    if (!gEmojiPack || entry >= exteria_emoji_entry_count) return nil;
    unsigned index = exteria_emoji_entries[entry].image;
    if (index >= exteria_emoji_image_count) return nil;
    const uint8_t *bytes = [gEmojiPack bytes];
    uint32_t offset, length;
    memcpy(&offset, bytes + 12 + 8 * index, 4);
    memcpy(&length, bytes + 16 + 8 * index, 4);
    if (offset > [gEmojiPack length] || length > [gEmojiPack length] - offset) return nil;
    image = SenkoEmojiDecode(bytes + offset, length);
    if (image) [gEmojiImages setObject:image forKey:name cost:56 * 56 * 4];
    else NSLog(@"senko: emoji image %u failed to decode", index);
    return image;
}

static NSAttributedString *SenkoEmojiText(NSString *text, UIFont *font,
                                         UIColor *color, BOOL *hasEmoji) {
    *hasEmoji = NO;
    if (![text length] || !font || !gEmojiPack) return nil;
    NSMutableString *visible = [NSMutableString stringWithCapacity:[text length]];
    NSMutableArray *runs = [NSMutableArray array];
    for (NSUInteger at = 0; at < [text length];) {
        NSUInteger used = 0;
        NSString *name = SenkoEmojiMatch(text, at, &used);
        if (name && used) {
            [runs addObject:[NSDictionary dictionaryWithObjectsAndKeys:
                name, @"name", [NSNumber numberWithUnsignedInteger:[visible length]], @"at", nil]];
            [visible appendString:@"\ufffc"];
            at += used;
            *hasEmoji = YES;
        } else {
            NSUInteger width = 1;
            uint32_t scalar = 0;
            width = SenkoEmojiScalar(text, at, &scalar);
            (void)scalar;
            [visible appendString:[text substringWithRange:NSMakeRange(at, width)]];
            at += width;
        }
    }
    CTFontRef ctFont = [font respondsToSelector:@selector(fontDescriptor)]
        ? CTFontCreateCopyWithAttributes((CTFontRef)font, font.pointSize, NULL, NULL)
        : CTFontCreateWithName((CFStringRef)font.fontName, font.pointSize, NULL);
    if (!ctFont) return nil;
    NSDictionary *base = [NSDictionary dictionaryWithObjectsAndKeys:
        (id)ctFont, (id)kCTFontAttributeName,
        (id)color.CGColor, (id)kCTForegroundColorAttributeName, nil];
    NSMutableAttributedString *styled = [[[NSMutableAttributedString alloc]
        initWithString:visible attributes:base] autorelease];
    ExteriaApplyFontFallback(styled, ctFont, font.pointSize);
    CFRelease(ctFont);
    for (NSDictionary *run in runs) {
        NSUInteger at = [[run objectForKey:@"at"] unsignedIntegerValue];
        SenkoEmojiRun *size = (SenkoEmojiRun *)calloc(1, sizeof *size);
        if (!size) return nil;
        size->side = font.pointSize * 1.25f;
        CTRunDelegateCallbacks callbacks = { kCTRunDelegateVersion1,
            SenkoEmojiRunFree, SenkoEmojiRunAscent,
            SenkoEmojiRunDescent, SenkoEmojiRunWidth };
        CTRunDelegateRef delegate = CTRunDelegateCreate(&callbacks, size);
        if (!delegate) { free(size); return nil; }
        NSRange one = NSMakeRange(at, 1);
        [styled addAttribute:(id)kCTRunDelegateAttributeName value:(id)delegate range:one];
        [styled addAttribute:kSenkoEmojiName value:[run objectForKey:@"name"] range:one];
        [styled addAttribute:(id)kCTForegroundColorAttributeName
                      value:(id)[UIColor clearColor].CGColor range:one];
        CFRelease(delegate);
    }
    return styled;
}

@interface UILabel (SenkoEmojiText)
- (void)senko_drawEmojiTextInRect:(CGRect)rect;
@end

@implementation UILabel (SenkoEmojiText)

- (void)senko_drawEmojiTextInRect:(CGRect)rect {
    if (![self.text length] || rect.size.width < 1.0f || rect.size.height < 1.0f) {
        [self senko_drawEmojiTextInRect:rect];
        return;
    }
    SenkoEmojiLoadNames();
    UIFont *font = self.font;
    BOOL hasEmoji = NO;
    NSAttributedString *styled = SenkoEmojiText(self.text, font,
                                                self.textColor, &hasEmoji);
    if (!styled) {
        [self senko_drawEmojiTextInRect:rect];
        return;
    }

    if (self.adjustsFontSizeToFitWidth && self.numberOfLines == 1) {
        CTLineRef whole = CTLineCreateWithAttributedString((CFAttributedStringRef)styled);
        CGFloat width = whole ? (CGFloat)CTLineGetTypographicBounds(whole, NULL, NULL, NULL) : 0;
        if (whole) CFRelease(whole);
        if (width > rect.size.width) {
            CGFloat size = MAX(10.0f, floorf(font.pointSize * rect.size.width / width));
            if (size < font.pointSize) {
                UIFont *smaller = [UIFont fontWithName:font.fontName size:size];
                if (smaller) {
                    font = smaller;
                    styled = SenkoEmojiText(self.text, font, self.textColor, &hasEmoji);
                }
            }
        }
    }

    CTTypesetterRef typesetter = CTTypesetterCreateWithAttributedString((CFAttributedStringRef)styled);
    if (!typesetter) { [self senko_drawEmojiTextInRect:rect]; return; }
    CTLineRef lines[64];
    NSUInteger count = 0, at = 0, length = [styled length];
    NSUInteger limit = self.numberOfLines > 0 ? MIN((NSUInteger)self.numberOfLines, 64u) : 64u;
    CGFloat lineHeight = MAX(font.lineHeight, font.pointSize * 1.12f);
    while (at < length && count < limit &&
           (count == 0 || (CGFloat)(count + 1) * lineHeight <= rect.size.height + 0.5f)) {
        CFIndex take = (self.numberOfLines == 1 || count + 1 == limit)
            ? (CFIndex)(length - at)
            : CTTypesetterSuggestLineBreak(typesetter, (CFIndex)at, rect.size.width);
        if (take < 1) take = 1;
        if ((NSUInteger)take > length - at) take = (CFIndex)(length - at);
        CTLineRef line = CTTypesetterCreateLine(typesetter, CFRangeMake((CFIndex)at, take));
        if (!line) break;
        CGFloat width = (CGFloat)CTLineGetTypographicBounds(line, NULL, NULL, NULL);
        if (width > rect.size.width || (count + 1 == limit && at + (NSUInteger)take < length)) {
            NSDictionary *tokenStyle = [NSDictionary dictionaryWithObjectsAndKeys:
                [styled attribute:(id)kCTFontAttributeName atIndex:0 effectiveRange:NULL],
                (id)kCTFontAttributeName,
                (id)self.textColor.CGColor, (id)kCTForegroundColorAttributeName, nil];
            CTLineRef token = CTLineCreateWithAttributedString((CFAttributedStringRef)
                [[[NSAttributedString alloc] initWithString:@"…"
                    attributes:tokenStyle] autorelease]);
            CTLineRef shortLine = token ? CTLineCreateTruncatedLine(line, rect.size.width,
                                                        kCTLineTruncationEnd, token) : NULL;
            if (shortLine) { CFRelease(line); line = shortLine; }
            if (token) CFRelease(token);
        }
        lines[count++] = line;
        at += (NSUInteger)take;
    }
    CFRelease(typesetter);
    if (!count) { [self senko_drawEmojiTextInRect:rect]; return; }

    /* a label shorter than its line (the 34 point title of the metro home sits in a 32 point label) centers the overflow like UILabel does; a top
       held at 0 put the baseline under the label and the clip cut the foot of the letters */
    CGFloat top = floorf((rect.size.height - count * lineHeight) * 0.5f);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) { for (NSUInteger i = 0; i < count; ++i) CFRelease(lines[i]); return; }
    CGContextSaveGState(ctx);
    CGContextClipToRect(ctx, rect);
    CGContextTranslateCTM(ctx, 0.0f, rect.origin.y + rect.size.height);
    CGContextScaleCTM(ctx, 1.0f, -1.0f);
    CGFloat ascent = CTFontGetAscent((CTFontRef)[styled attribute:(id)kCTFontAttributeName
                                                         atIndex:0 effectiveRange:NULL]);
    for (NSUInteger i = 0; i < count; ++i) {
        CGFloat width = (CGFloat)CTLineGetTypographicBounds(lines[i], NULL, NULL, NULL);
        CGFloat x = rect.origin.x;
        if (self.textAlignment == NSTextAlignmentCenter) x += MAX(0.0f, (rect.size.width - width) * 0.5f);
        else if (self.textAlignment == NSTextAlignmentRight) x += MAX(0.0f, rect.size.width - width);
        CGFloat baseline = rect.size.height - top - i * lineHeight - ascent;
        CGContextSetTextPosition(ctx, x, baseline);
        CTLineDraw(lines[i], ctx);
    }
    CGContextRestoreGState(ctx);

    CGContextSaveGState(ctx);
    CGContextClipToRect(ctx, rect);
    for (NSUInteger i = 0; i < count; ++i) {
        CGFloat width = (CGFloat)CTLineGetTypographicBounds(lines[i], NULL, NULL, NULL);
        CGFloat x = rect.origin.x;
        if (self.textAlignment == NSTextAlignmentCenter) x += MAX(0.0f, (rect.size.width - width) * 0.5f);
        else if (self.textAlignment == NSTextAlignmentRight) x += MAX(0.0f, rect.size.width - width);
        for (id run in (NSArray *)CTLineGetGlyphRuns(lines[i])) {
            NSDictionary *attrs = (NSDictionary *)CTRunGetAttributes((CTRunRef)run);
            NSString *name = [attrs objectForKey:kSenkoEmojiName];
            if (!name) continue;
            UIImage *image = SenkoEmojiImage(name);
            if (!image) continue;
            CFRange range = CTRunGetStringRange((CTRunRef)run);
            CGFloat offset = CTLineGetOffsetForStringIndex(lines[i], range.location, NULL);
            CGFloat side = font.pointSize * 1.25f;
            CGRect imageRect = CGRectMake(x + offset,
                rect.origin.y + top + i * lineHeight + (lineHeight - side) * 0.5f,
                side, side);
            [image drawInRect:imageRect];
        }
        CFRelease(lines[i]);
    }
    CGContextRestoreGState(ctx);
}

@end

@interface UITextField (SenkoEmojiText)
- (void)senko_drawEmojiFieldTextInRect:(CGRect)rect;
@end

@implementation UITextField (SenkoEmojiText)

- (void)senko_drawEmojiFieldTextInRect:(CGRect)rect {
    if (!self.isFirstResponder && [self.text length] &&
        rect.size.width > 0.0f && rect.size.height > 0.0f) {
        SenkoEmojiLoadNames();
        BOOL hasEmoji = NO;
        SenkoEmojiText(self.text, self.font, self.textColor, &hasEmoji);
        if (hasEmoji) {
            UILabel *label = [[[UILabel alloc] initWithFrame:rect] autorelease];
            label.backgroundColor = [UIColor clearColor];
            label.text = self.text;
            label.font = self.font;
            label.textColor = self.textColor;
            label.textAlignment = self.textAlignment;
            label.numberOfLines = 1;
            [label drawTextInRect:rect];
            return;
        }
    }
    [self senko_drawEmojiFieldTextInRect:rect];
}

@end

/* the same emoji pack is used on every system */
void SenkoEmojiTextInstall(void) {
    static BOOL installed = NO;
    if (installed) return;
    Method old = class_getInstanceMethod([UILabel class], @selector(drawTextInRect:));
    Method replacement = class_getInstanceMethod([UILabel class], @selector(senko_drawEmojiTextInRect:));
    if (old && replacement) {
        method_exchangeImplementations(old, replacement);
        installed = YES;
    }
    old = class_getInstanceMethod([UITextField class], @selector(drawTextInRect:));
    replacement = class_getInstanceMethod([UITextField class],
                                          @selector(senko_drawEmojiFieldTextInRect:));
    if (old && replacement) method_exchangeImplementations(old, replacement);
}
