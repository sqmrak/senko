#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

/* the cover shown over the first screen at launch: an orange gradient, the fox
   that wobbles in, the name under it and a faint credit line right below.
   it removes itself, so the caller keeps nothing */
@interface SenkoSplashView : UIView {
    CAGradientLayer *_gradient;
    UIImageView *_hero;
    UILabel *_name;
    UILabel *_credit;
}
/* the mid orange of the window behind the cover. the cover and the launch images
   (Default*.png) run the same top to bottom gradient, 255, 170, 66 to 235, 97, 26,
   so nothing between the system launch and the cover shows another colour */
+ (UIColor *)launchColor;
+ (void)presentOverWindow:(UIWindow *)window;
@end
