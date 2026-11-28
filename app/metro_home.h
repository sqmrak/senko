#import <UIKit/UIKit.h>
#import "toggle.h"

@interface SenkoMetroHome : UIScrollView {
@public
    UIControl *connect;
    UIControl *server;
    UIControl *routing;
    UIControl *statistics;
    UIControl *settings;
    SenkoToggle *toggle;
    UILabel *status;
    UILabel *serverValue;
    UILabel *message;
@private
    UIImageView *_tail;
    UILabel *_brand;
    UILabel *_credit;
    UIView *_connectTile;
}
- (void)applyTheme;
- (void)relocalize;
@end
