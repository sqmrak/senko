#import <UIKit/UIKit.h>

/* the switch every screen uses in place of UISwitch: a 52 by 32 track with a
   small thumb on the left when off and a full thumb on the right when on,
   travelling on the wobble curve. it keeps the parts of the UISwitch api the
   screens call, and sends UIControlEventValueChanged on a tap only */
@interface SenkoToggle : UIControl {
    UIView *_track;
    UIView *_thumb;
    UIColor *_onTintColor;
    BOOL _on;
}
@property(nonatomic, assign, getter=isOn) BOOL on;
/* the lit track colour; nil takes the accent of the current theme */
@property(nonatomic, retain) UIColor *onTintColor;
- (void)setOn:(BOOL)on animated:(BOOL)animated;
/* the colours of the current theme, for a switch that outlives a theme change */
- (void)applyTheme;
@end
