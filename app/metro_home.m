#import "metro_home.h"
#import "ui_theme.h"
#import "app_common.h"

static UILabel *MetroLabel(UIView *parent, CGFloat size) {
    UILabel *label = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
    label.backgroundColor = [UIColor clearColor];
    label.textColor = [UIColor whiteColor];
    label.font = SenkoFontTitle(size);
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    [parent addSubview:label];
    return label;
}

@interface SenkoMetroTile : UIControl {
@public
    UIImageView *icon;
    UILabel *title;
    UILabel *value;
    UILabel *arrow;
}
- (id)initWithIcon:(NSString *)name;
@end

@implementation SenkoMetroTile
- (id)initWithIcon:(NSString *)name {
    if ((self = [super initWithFrame:CGRectZero])) {
        icon = [[[UIImageView alloc] initWithImage:TintedIconNamed(name, 30, [UIColor whiteColor])] autorelease];
        icon.contentMode = UIViewContentModeScaleAspectFit;
        [self addSubview:icon];
        title = MetroLabel(self, 20);
        value = MetroLabel(self, 13);
        value.textColor = [UIColor colorWithWhite:1 alpha:0.78f];
        arrow = MetroLabel(self, 26);
        arrow.text = @"›";
        arrow.textAlignment = NSTextAlignmentCenter;
        self.isAccessibilityElement = YES;
        self.accessibilityTraits = UIAccessibilityTraitButton;
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    CGFloat pad = 14;
    if (h < 100) {
        icon.frame = CGRectMake(pad, (h - 30) / 2, 30, 30);
        title.frame = CGRectMake(52, (h - 44) / 2, MAX(0, w - 78), 24);
        value.frame = CGRectMake(52, (h - 44) / 2 + 24, MAX(0, w - 78), 20);
        value.hidden = NO;
    } else {
        icon.frame = CGRectMake(pad, 12, 30, 30);
        title.frame = CGRectMake(pad, h - 58, MAX(0, w - 28), 25);
        value.frame = CGRectMake(pad, h - 31, MAX(0, w - 48), 19);
        value.hidden = NO;
    }
    arrow.frame = CGRectMake(w - 32, h - 35, 24, 27);
}
@end

/* "by sqmrak" stands right of the name on the same baseline. the name keeps the whole width it was given, so nothing can cut it; the line starts
   after the measured text with slack, the title font is drawn a little wider than it is measured */
static void MetroPlaceBrand(UILabel *brand, UILabel *credit, CGRect brandFrame, CGFloat right) {
    brand.frame = brandFrame;
    brand.lineBreakMode = NSLineBreakByClipping;
    CGFloat nameWidth = ceilf([brand.text sizeWithFont:brand.font].width * 1.06f) + 10;
    CGFloat baseline = brandFrame.origin.y + (brandFrame.size.height - brand.font.lineHeight) * 0.5f + brand.font.ascender;
    CGFloat x = brandFrame.origin.x + nameWidth;
    credit.frame = CGRectMake(x, floorf(baseline - credit.font.ascender), MAX((CGFloat)0, right - x), ceilf(credit.font.lineHeight));
}

@implementation SenkoMetroHome
- (id)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.showsHorizontalScrollIndicator = NO;
        _tail = [[[UIImageView alloc] initWithImage:[UIImage imageNamed:@"metro-tail.png"]] autorelease];
        _tail.contentMode = UIViewContentModeScaleAspectFit;
        [self addSubview:_tail];
        _brand = MetroLabel(self, 34);
        _brand.text = @"senko";
        _credit = MetroLabel(self, 14);
        _credit.text = @"by sqmrak :3";
        _connectTile = [[[UIView alloc] initWithFrame:CGRectZero] autorelease];
        [self addSubview:_connectTile];
        connect = [[[UIControl alloc] initWithFrame:CGRectZero] autorelease];
        connect.accessibilityLabel = SenkoLocalizedText(@"Connect");
        [_connectTile addSubview:connect];
        UILabel *vpn = MetroLabel(_connectTile, 30);
        vpn.tag = 21;
        vpn.text = @"VPN";
        status = MetroLabel(_connectTile, 19);
        status.textColor = [UIColor colorWithWhite:1 alpha:0.8f];
        message = MetroLabel(_connectTile, 12);
        message.textColor = [UIColor colorWithWhite:1 alpha:0.8f];
        toggle = [[[SenkoToggle alloc] initWithFrame:CGRectZero] autorelease];
        [_connectTile addSubview:toggle];
        server = [[[SenkoMetroTile alloc] initWithIcon:@"glyph-globe.png"] autorelease];
        routing = [[[SenkoMetroTile alloc] initWithIcon:@"glyph-split.png"] autorelease];
        statistics = [[[SenkoMetroTile alloc] initWithIcon:@"glyph-chart.png"] autorelease];
        settings = [[[SenkoMetroTile alloc] initWithIcon:@"glyph-gear.png"] autorelease];
        serverValue = ((SenkoMetroTile *)server)->value;
        for (UIView *tile in [NSArray arrayWithObjects:server, routing, statistics, settings, nil]) [self addSubview:tile];
        [self relocalize];
        [self applyTheme];
    }
    return self;
}
- (void)relocalize {
    ((SenkoMetroTile *)server)->title.text = SenkoLocalizedText(@"Server");
    ((SenkoMetroTile *)routing)->title.text = SenkoLocalizedText(@"Routing");
    ((SenkoMetroTile *)statistics)->title.text = SenkoLocalizedText(@"Statistics");
    ((SenkoMetroTile *)settings)->title.text = SenkoLocalizedText(@"Settings");
    for (SenkoMetroTile *tile in [NSArray arrayWithObjects:server, routing, statistics, settings, nil]) tile.accessibilityLabel = tile->title.text;
    connect.accessibilityLabel = SenkoLocalizedText(@"Connect");
}
- (void)applyTheme {
    _brand.textColor = kInk;
    _credit.textColor = kInkMuted;
    _brand.font = SenkoFontTitle(34);
    _credit.font = SenkoFontTitle(14);
    status.font = SenkoFontTitle(19);
    message.font = SenkoFontTitle(12);
    ((UILabel *)[_connectTile viewWithTag:21]).font = SenkoFontTitle(30);
    for (SenkoMetroTile *tile in [NSArray arrayWithObjects:server, routing, statistics, settings, nil]) {
        tile->title.font = SenkoFontTitle(20);
        tile->value.font = SenkoFontTitle(13);
    }
    for (UIView *tile in [NSArray arrayWithObjects:_connectTile, server, routing, statistics, settings, nil]) tile.backgroundColor = kAccentBlue;
    /* the tile is the accent, so the lit track is the darker accent and the white thumb stays readable */
    toggle.onTintColor = kAccentBlueLo;
    [toggle applyTheme];
    [self setNeedsLayout];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    if (w >= 700 && w > self.bounds.size.height) {
        CGFloat content = MIN((CGFloat)1000, w - 48);
        CGFloat x = floorf((w - content) / 2), gap = 10;
        CGFloat left = floorf((content - gap) * 0.45f), right = content - gap - left;
        CGFloat rx = x + left + gap, half = floorf((right - gap) / 2);
        _tail.frame = CGRectMake(x, 12, 52, 52);
        MetroPlaceBrand(_brand, _credit, CGRectMake(x + 64, 12, left - 64, 37), x + left);
        _connectTile.frame = CGRectMake(x, 82, left, 210);
        connect.frame = _connectTile.bounds;
        [_connectTile viewWithTag:21].frame = CGRectMake(18, 28, left - 36, 40);
        status.frame = CGRectMake(18, 76, MAX(0, left - 125), 28);
        message.frame = CGRectMake(18, 150, left - 36, 24);
        CGSize size = toggle.bounds.size;
        toggle.frame = CGRectMake(left - size.width - 18, 76, size.width, size.height);
        server.frame = CGRectMake(rx, 12, half, 125);
        routing.frame = CGRectMake(rx + half + gap, 12, right - half - gap, 125);
        statistics.frame = CGRectMake(rx, 147, half, 125);
        settings.frame = CGRectMake(rx + half + gap, 147, right - half - gap, 125);
        self.contentSize = CGSizeMake(w, 302);
        return;
    }
    CGFloat margin = 16, content = MIN((CGFloat)520, MAX((CGFloat)1, w - 2 * margin));
    CGFloat x = floorf((w - content) / 2), y = 8, gap = 8;
    CGFloat available = self.bounds.size.height;
    CGFloat header = available < 500 ? 50 : 62;
    CGFloat hero = MIN((CGFloat)150, MAX((CGFloat)105, floorf((available - header - 4 * gap) * 0.36f)));
    CGFloat tileHeight = MIN((CGFloat)150, MAX((CGFloat)80, floorf((available - header - hero - 4 * gap) / 2)));
    CGFloat logo = header - 8;
    _tail.frame = CGRectMake(x, y, logo, logo);
    MetroPlaceBrand(_brand, _credit, CGRectMake(x + logo + 10, y, content - logo - 10, 32), x + content);
    y += header;
    _connectTile.frame = CGRectMake(x, y, content, hero);
    connect.frame = _connectTile.bounds;
    [_connectTile viewWithTag:21].frame = CGRectMake(16, 8, content - 32, 38);
    status.frame = CGRectMake(16, 44, MAX(0, content - 116), 26);
    message.frame = CGRectMake(16, hero - 27, MAX(0, content - 32), 20);
    CGSize switchSize = toggle.bounds.size;
    toggle.frame = CGRectMake(content - switchSize.width - 18, 42, switchSize.width, switchSize.height);
    y += hero + gap;
    CGFloat half = floorf((content - gap) / 2);
    server.frame = CGRectMake(x, y, half, tileHeight);
    routing.frame = CGRectMake(x + half + gap, y, content - half - gap, tileHeight);
    y += tileHeight + gap;
    statistics.frame = CGRectMake(x, y, half, tileHeight);
    settings.frame = CGRectMake(x + half + gap, y, content - half - gap, tileHeight);
    y += tileHeight;
    self.contentSize = CGSizeMake(w, MAX(available, y + 8));
}
@end
