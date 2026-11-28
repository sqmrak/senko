#import "toggle.h"
#import "ui_theme.h"
#import "senko_animation.h"

static const CGFloat kToggleWidth = 52.0f;
static const CGFloat kToggleHeight = 32.0f;
static const CGFloat kToggleThumb = 24.0f;
static const CGFloat kToggleInset = 4.0f;
/* the off thumb is the full thumb scaled down, the transform carries both */
static const CGFloat kToggleOffScale = 0.667f;

@implementation SenkoToggle
@synthesize on = _on;
@synthesize onTintColor = _onTintColor;

- (id)initWithFrame:(CGRect)frame {
    (void)frame;
    self = [super initWithFrame:CGRectMake(0.0f, 0.0f, kToggleWidth, kToggleHeight)];
    if (!self) return nil;
    _track = [[UIView alloc] initWithFrame:self.bounds];
    _track.userInteractionEnabled = NO;
    _track.layer.cornerRadius = kToggleHeight / 2.0f;
    [self addSubview:_track];
    _thumb = [[UIView alloc] initWithFrame:CGRectMake(kToggleInset,
        (kToggleHeight - kToggleThumb) / 2.0f, kToggleThumb, kToggleThumb)];
    _thumb.userInteractionEnabled = NO;
    _thumb.layer.cornerRadius = kToggleThumb / 2.0f;
    [self addSubview:_thumb];
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    [self addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
    [self applyTheme];
    return self;
}

- (void)dealloc {
    [_track release];
    [_thumb release];
    [_onTintColor release];
    [super dealloc];
}

- (CGSize)sizeThatFits:(CGSize)size {
    (void)size;
    return CGSizeMake(kToggleWidth, kToggleHeight);
}

/* small and left when off, full size and moved to the right edge when on */
- (CGAffineTransform)thumbTransform {
    return _on ? CGAffineTransformMakeTranslation(kToggleWidth - kToggleHeight, 0.0f)
               : CGAffineTransformMakeScale(kToggleOffScale, kToggleOffScale);
}

- (void)paintParts {
    UIColor *lit = _onTintColor ? _onTintColor : kAccentBlue;
    _track.backgroundColor = _on ? lit : kWell;
    _track.layer.borderWidth = _on ? 0.0f : 2.0f;
    _track.layer.borderColor = [kInkMuted CGColor];
    _thumb.backgroundColor = _on ? [UIColor whiteColor] : kInkMuted;
    self.alpha = self.enabled ? 1.0f : 0.4f;
    self.accessibilityValue = _on ? @"1" : @"0";
}

- (void)applyTheme {
    [self paintParts];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (![[_thumb.layer animationKeys] count])
        _thumb.transform = [self thumbTransform];
    [CATransaction commit];
}

- (void)setEnabled:(BOOL)enabled {
    [super setEnabled:enabled];
    self.alpha = enabled ? 1.0f : 0.4f;
}

- (void)setOnTintColor:(UIColor *)color {
    if (color == _onTintColor) return;
    [_onTintColor release];
    _onTintColor = [color retain];
    [self applyTheme];
}

- (BOOL)isOn { return _on; }
- (void)setOn:(BOOL)on { [self setOn:on animated:NO]; }

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    if (on == _on) {
        [self applyTheme];
        return;
    }
    _on = on;
    if (animated && self.window) {
        SenkoMotionAnimate(_thumb, [self thumbTransform], 1.0f, SENKO_MOTION_WOBBLE, 0.0, nil);
        [UIView animateWithDuration:0.2 animations:^{ [self paintParts]; }];
    } else {
        [self applyTheme];
    }
}

- (void)tapped {
    [self setOn:!_on animated:YES];
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

@end
