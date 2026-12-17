#ifndef SENKO_APP_COMMON_H
#define SENKO_APP_COMMON_H

#import <Foundation/Foundation.h>
#import "ios_compat.h"
#import "senko_dialog.h"
#import "senko_animation.h"
#import "control_client.h"
#include "../common/senko_paths.h"

#define SENKO_SOCK @"/var/tmp/senkod.sock"
#define SENKO_VERSION @"v4.6.0-stable"
/* quick connect: the connect button dials whichever server answers fastest */
#define SENKO_AUTO_SERVER_KEY @"SenkoAutoServer"
#define SENKO_SNOW_KEY @"SenkoFallingSnow"
#define SENKO_PINNED_SUB_URL_KEY @"SenkoPinnedSubscriptionURL"
#define SENKO_AWG_PROFILE_KEY @"SenkoAWGProfilePath"
#define SENKO_AWG_PROFILE_PATH @SENKO_AWG_PROFILE_FILE
/* what the app knows of an amnezia premium profile; the key itself stays in senkod */
#define SENKO_PREMIUM_COUNTRY_KEY @"SenkoPremiumCountry"
#define SENKO_PREMIUM_COUNTRIES_KEY @"SenkoPremiumCountries"
#define SENKO_PREMIUM_EXPIRES_KEY @"SenkoPremiumExpires"
#define SENKO_SELECTED_BACKEND_KEY @"SenkoSelectedBackend"
#define SENKO_WIDGET_TOGGLE_NOTIFICATION @"SenkoWidgetToggleNotification"
/* springboard reads this marker instead of the app defaults, which live in a
   domain it cannot see. present means the injected status bar badge stays off */
#define SENKO_VPN_BADGE_OFF_PATH "/var/mobile/Library/Preferences/com.senko.status.off"
#define SENKO_LANGUAGE_KEY @"SenkoLanguage"
/* 0 keeps the order the daemon stores, 1 sorts by name, 2 by latency */
#define SENKO_SERVER_SORT_KEY @"SenkoServerSort"
/* the developer section is a property of this device, not of the profile, so it
   lives in the app defaults and stays out of the config backup */
#define SENKO_DEV_MENU_KEY @"SenkoDeveloperMenu"

typedef enum {
    SenkoSortManual = 0,
    SenkoSortName,
    SenkoSortPing
} SenkoServerSort;

typedef NS_ENUM(NSInteger, SenkoLanguage) {
    SenkoLanguageEnglish = 0,
    SenkoLanguageRussian = 1,
    SenkoLanguageChinese = 2
};

typedef NS_ENUM(NSInteger, SenkoBackendKind) {
    SenkoBackendServer = 0,
    SenkoBackendAmneziaWG = 1,
    SenkoBackendNone = 2
};

/* the frame counter overlay. live glass costs real frames on an iphone 4, and
   "it feels slow" is not something a theme change can be judged against */
#define SENKO_FPS_OVERLAY_KEY @"SenkoDeveloperFPSOverlay"

/* the developer section: five taps on the version line in About turn it on,
   five taps on its own header turn it off again */
BOOL SenkoDevMenuEnabled(void);
void SenkoSetDevMenuEnabled(BOOL enabled);
/* count a tap and answer how many are still needed, 0 once it fired. the
   counter is shared so the About line and the settings header behave alike */
int SenkoDevMenuTapsLeft(void);
void SenkoDevMenuResetTaps(void);

/* first and last four characters of a secret, for a screen whose whole point is
   being photographed and sent to someone. a value too short to keep any middle
   is replaced outright rather than half shown */
NSString *SenkoMaskSecret(NSString *value);

/* the frame counter. it draws in its own window above everything, so it
   survives a screen push and does not change any layout it measures */
BOOL SenkoFPSOverlayEnabled(void);
void SenkoFPSOverlaySetEnabled(BOOL enabled);

/* how this device gets TLS 1.3, in the ui language */
NSString *SenkoAboutTLSMode(void);
BOOL SenkoAutoServerEnabled(void);
void SenkoSetAutoServerEnabled(BOOL enabled);
/* falling snow on the main screen. it takes the place of whatever the theme drops */
extern NSString * const SenkoSnowDidChangeNotification;
BOOL SenkoSnowEnabled(void);
void SenkoSetSnowEnabled(BOOL enabled);

/* 1.2 MB style sizes and 3.4 Mbit/s style rates in the ui language */
NSString *SenkoFormatBytes(unsigned long long value);
NSString *SenkoFormatRate(double bytesPerSecond);

/* the device id the daemon actually sends, read from the file both processes
   share. nil until the daemon has written one */
NSString *SenkoSharedDeviceHWID(void);
extern NSString * const SenkoLanguageDidChangeNotification;
BOOL SenkoLanguageIsRussian(void);
BOOL SenkoLanguageIsChinese(void);
void SenkoSetLanguage(SenkoLanguage language);
NSString *SenkoLanguageName(void);
/* "6 hours" in the current language, with the russian plural form */
NSString *SenkoHoursText(int hours);
NSString *SenkoLocalizedText(NSString *text);
NSString *SenkoHumanReadableError(NSString *text);
NSString *SenkoRedactSecrets(NSString *text);
void SenkoLocalizationInstall(void);
void SenkoRelocalizeAllWindows(void);

@class EditServerVC;
@class FileImportVC;
@class EditSubscriptionVC;
@class EditAWGVC;
@class SettingsVC;
@class MainVC;
@class AboutVC;
@class LogsVC;
@class SubscriptionInfoVC;

@protocol FileImportDelegate
- (void)fileImportVCDidCancel:(FileImportVC *)vc;
- (void)fileImportVC:(FileImportVC *)vc didPickPath:(NSString *)path;
@end

@protocol EditServerDelegate
- (void)editServerVC:(EditServerVC *)vc saveLink:(NSString *)link index:(int)idx;
@end

@protocol EditSubscriptionDelegate
- (void)editSubscriptionVC:(EditSubscriptionVC *)vc
          saveSubWithIndex:(int)idx
                      name:(NSString *)name
                       url:(NSString *)url
                    header:(NSString *)header;
@end

@protocol EditAWGDelegate
- (void)editAWGVC:(EditAWGVC *)vc saveConfig:(NSString *)config;
@end

@interface MainVC : UIViewController
@end

@interface SettingsVC : UIViewController <UITableViewDataSource, UITableViewDelegate,
                                          FileImportDelegate, EditServerDelegate>
@end

@interface AboutVC : UIViewController
@end

@interface LogsVC : UIViewController <UISearchBarDelegate>
@end

/* the tunnel session and subscription usage, read from the daemon on its own */
#define SENKO_HISTORY_KEY @"senko.connection.history"
@interface StatsVC : UIViewController
@end

@interface SubscriptionInfoVC : UIViewController
- (id)initWithSubscription:(SenkoSub *)sub;
@end

@interface EditServerVC : UIViewController
- (id)initWithLink:(NSString *)link index:(int)idx delegate:(id<EditServerDelegate>)delegate;
@end

@interface EditAWGVC : UIViewController
- (id)initWithConfig:(NSString *)config delegate:(id<EditAWGDelegate>)delegate;
@end

@interface EditSubscriptionVC : UIViewController
- (id)initWithSub:(SenkoSub *)sub delegate:(id<EditSubscriptionDelegate>)delegate;
@end

@interface FileImportVC : UIViewController
- (id)initWithPath:(NSString *)path delegate:(id<FileImportDelegate>)delegate;
@end

#endif
