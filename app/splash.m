#import "splash.h"
#import "ui_theme.h"
#import "senko_animation.h"

/* how long the finished splash stays before it fades, and how long the fade takes */
static const NSTimeInterval kSplashHold = 1.7;
static const NSTimeInterval kSplashFade = 0.4;
static const CGFloat kSplashCreditAlpha = 0.55f;

/* the splash lettering is a geometric sans like the sister browser's wordmark.
   poppins ships in the bundle, so ios 5 and 6 draw it too; the ladder only
   matters when the font files are missing */
static UIFont *SplashFace(CGFloat size, BOOL bold) {
    UIFont *face = [UIFont fontWithName:bold ? @"Poppins-Bold" : @"Poppins-Medium" size:size];
    if (face) return face;
    return bold ? SenkoFontDisplay(size) : SenkoFontText(size, NO);
}

@implementation SenkoSplashView

+ (UIColor *)launchColor {
    return [UIColor colorWithRed:250.0f / 255.0f green:133.0f / 255.0f blue:36.0f / 255.0f alpha:1.0f];
}

+ (void)presentOverWindow:(UIWindow *)window {
    if (!window) return;
    SenkoSplashView *splash = [[[SenkoSplashView alloc] initWithFrame:window.bounds] autorelease];
    [window addSubview:splash];
    [splash play];
}

- (id)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    /* a touch must not reach the screen under a cover that is about to leave */
    self.userInteractionEnabled = YES;
    self.backgroundColor = [SenkoSplashView launchColor];
/* the same two stops as the launch images, straight down, so the cover takes
   over from the system screen without a visible step */
    _gradient = [[CAGradientLayer layer] retain];
    _gradient.colors = [NSArray arrayWithObjects:
        (id)[UIColor colorWithRed:255.0f / 255.0f green:170.0f / 255.0f blue:66.0f / 255.0f alpha:1.0f].CGColor,
        (id)[UIColor colorWithRed:235.0f / 255.0f green:97.0f / 255.0f blue:26.0f / 255.0f alpha:1.0f].CGColor, nil];
    _gradient.startPoint = CGPointMake(0.5f, 0.0f);
    _gradient.endPoint = CGPointMake(0.5f, 1.0f);
    [self.layer addSublayer:_gradient];

    NSString *path = [[NSBundle mainBundle] pathForResource:@"splash-fox" ofType:@"png"];
    UIImage *fox = path ? [UIImage imageWithContentsOfFile:path] : nil;
    _hero = [[UIImageView alloc] initWithImage:fox];
    _hero.contentMode = UIViewContentModeScaleAspectFit;
    [self addSubview:_hero];

    _name = [[UILabel alloc] initWithFrame:CGRectZero];
    _name.backgroundColor = [UIColor clearColor];
    _name.textColor = [UIColor whiteColor];
    _name.textAlignment = NSTextAlignmentCenter;
    _name.font = SplashFace(44.0f, YES);
    _name.text = @"senko";
    [self addSubview:_name];

    _credit = [[UILabel alloc] initWithFrame:CGRectZero];
    _credit.backgroundColor = [UIColor clearColor];
    _credit.textColor = [UIColor whiteColor];
    _credit.textAlignment = NSTextAlignmentCenter;
    _credit.font = SplashFace(15.0f, NO);
    _credit.text = @"by sqmrak :3";
    _credit.alpha = 0.0f;
    [self addSubview:_credit];
    return self;
}

- (void)dealloc {
    [_gradient release];
    [_hero release];
    [_name release];
    [_credit release];
    [super dealloc];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize size = self.bounds.size;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    _gradient.frame = self.bounds;
    [CATransaction commit];
    CGFloat side = fminf(fmaxf(fminf(size.width, size.height) * 0.46f, 120.0f), 260.0f);
    _hero.bounds = CGRectMake(0.0f, 0.0f, side, side);
    _hero.center = CGPointMake(size.width / 2.0f, size.height / 2.0f - 50.0f);
    [_name sizeToFit];
    _name.center = CGPointMake(size.width / 2.0f,
                               CGRectGetMaxY(_hero.frame) + 14.0f + _name.bounds.size.height / 2.0f);
    [_credit sizeToFit];
    _credit.center = CGPointMake(size.width / 2.0f,
        CGRectGetMaxY(_name.frame) + 4.0f + _credit.bounds.size.height / 2.0f);
}

/* the fox wobbles in, the name rises behind it, the credit fades up last and
   the whole cover leaves once the line has had time to be read */
- (void)play {
    BOOL still = SenkoReduceMotion();
    if (!still) {
        SenkoMotionEnter(_hero, CGAffineTransformMakeScale(0.5f, 0.5f), 0.0f,
                         SENKO_MOTION_WOBBLE, 0.0);
        _name.alpha = 0.0f;
        _name.transform = CGAffineTransformMakeTranslation(0.0f, 14.0f);
        [UIView animateWithDuration:0.45 delay:0.1 options:UIViewAnimationOptionCurveEaseOut
                         animations:^{
            _name.alpha = 1.0f;
            _name.transform = CGAffineTransformIdentity;
        } completion:nil];
        [UIView animateWithDuration:0.5 delay:0.55 options:UIViewAnimationOptionCurveEaseOut
                         animations:^{ _credit.alpha = kSplashCreditAlpha; } completion:nil];
    } else {
        _credit.alpha = kSplashCreditAlpha;
    }
    [self performSelector:@selector(leave) withObject:nil
               afterDelay:still ? 0.8 : kSplashHold];
}

- (void)leave {
    [UIView animateWithDuration:kSplashFade animations:^{ self.alpha = 0.0f; }
                     completion:^(BOOL finished) {
        (void)finished;
        [self removeFromSuperview];
    }];
}

@end
