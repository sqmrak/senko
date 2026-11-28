#import "theme_def.h"
#import "ui_theme.h"

/* one accent on pure black or white, tiles are flat fills with no gradient:
   every hi/lo pair below is the same colour so no screen can draw relief */
static void FillLight(void) {
    SenkoThemeSetSlot(&kBG,         SenkoThemeC(1.000, 1.000, 1.000));
    SenkoThemeSetSlot(&kBGBot,      SenkoThemeC(1.000, 1.000, 1.000));
    SenkoThemeSetSlot(&kFelt,       SenkoThemeC(1.000, 1.000, 1.000));
    SenkoThemeSetSlot(&kConnOn,     SenkoThemeC(0.850, 0.310, 0.000));
    SenkoThemeSetSlot(&kConnOnLo,   SenkoThemeC(0.850, 0.310, 0.000));
    SenkoThemeSetSlot(&kIdleGrey,   SenkoThemeC(0.600, 0.600, 0.600));
    SenkoThemeSetSlot(&kIdleGreyLo, SenkoThemeC(0.600, 0.600, 0.600));
    SenkoThemeSetSlot(&kInk,        SenkoThemeC(0.000, 0.000, 0.000));
    SenkoThemeSetSlot(&kInkMuted,   SenkoThemeC(0.400, 0.400, 0.400));
    SenkoThemeSetSlot(&kAccentBlue, SenkoThemeC(0.850, 0.310, 0.000));
    SenkoThemeSetSlot(&kAccentBlueLo, SenkoThemeC(0.700, 0.240, 0.000));
    SenkoThemeSetSlot(&kChromeHi,   SenkoThemeC(1.000, 1.000, 1.000));
    SenkoThemeSetSlot(&kChromeLo,   SenkoThemeC(1.000, 1.000, 1.000));
    SenkoThemeSetSlot(&kCellHi,     SenkoThemeC(0.902, 0.902, 0.902));
    SenkoThemeSetSlot(&kCellLo,     SenkoThemeC(0.902, 0.902, 0.902));
    SenkoThemeSetSlot(&kWell,       SenkoThemeC(0.851, 0.851, 0.851));
}

/* the dark palette keeps the orange bright against black */
static void FillDark(void) {
    SenkoThemeSetSlot(&kBG,         SenkoThemeC(0.000, 0.000, 0.000));
    SenkoThemeSetSlot(&kBGBot,      SenkoThemeC(0.000, 0.000, 0.000));
    SenkoThemeSetSlot(&kFelt,       SenkoThemeC(0.000, 0.000, 0.000));
    SenkoThemeSetSlot(&kConnOn,     SenkoThemeC(0.900, 0.340, 0.000));
    SenkoThemeSetSlot(&kConnOnLo,   SenkoThemeC(0.900, 0.340, 0.000));
    SenkoThemeSetSlot(&kIdleGrey,   SenkoThemeC(0.349, 0.349, 0.349));
    SenkoThemeSetSlot(&kIdleGreyLo, SenkoThemeC(0.349, 0.349, 0.349));
    SenkoThemeSetSlot(&kInk,        SenkoThemeC(1.000, 1.000, 1.000));
    SenkoThemeSetSlot(&kInkMuted,   SenkoThemeC(0.640, 0.640, 0.640));
    SenkoThemeSetSlot(&kAccentBlue, SenkoThemeC(0.900, 0.340, 0.000));
    SenkoThemeSetSlot(&kAccentBlueLo, SenkoThemeC(0.700, 0.240, 0.000));
    SenkoThemeSetSlot(&kChromeHi,   SenkoThemeC(0.000, 0.000, 0.000));
    SenkoThemeSetSlot(&kChromeLo,   SenkoThemeC(0.000, 0.000, 0.000));
    SenkoThemeSetSlot(&kCellHi,     SenkoThemeC(0.122, 0.122, 0.122));
    SenkoThemeSetSlot(&kCellLo,     SenkoThemeC(0.122, 0.122, 0.122));
    SenkoThemeSetSlot(&kWell,       SenkoThemeC(0.082, 0.082, 0.082));
}

/* radius 1 because SenkoThemeCardRadius reads anything under 0.5 as unset and
   falls back to 10 */
const SenkoThemeDef kSenkoThemeMetro = {
    "senko-metro",
    "Senko-Metro",
    "flat tiles, light type, one accent",
    SenkoThemeCapFlat | SenkoThemeCapMetro,
    1.0f,
    FillLight,
    FillDark,
    "metro windows phone wp",
    SENKO_THEME_GROUP_CUSTOM
};
