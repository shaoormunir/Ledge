// iTerm2 Dropdown, 2026-12-14. Small, testable policies shared by the view and controller.
#pragma once
#import <Cocoa/Cocoa.h>
#import <QuartzCore/QuartzCore.h>

static inline NSTimeInterval iTermDropdownDuration(id overrideValue,
                                                  NSTimeInterval base,
                                                  BOOL opening) {
    if ([overrideValue isKindOfClass:NSNumber.class]) {
        const double seconds = [overrideValue doubleValue];
        if (isfinite(seconds) && seconds >= 0 && seconds <= 2) {
            return seconds;
        }
    }
    return opening ? base : base * 0.7;
}

static inline CAMediaTimingFunction *iTermDropdownCurve(BOOL opening) {
    return opening ? [CAMediaTimingFunction functionWithControlPoints:0.20f :0.80f :0.20f :1.0f]
                   : [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn];
}

// Preserve the canonical top edge (including menu bar and safe-area insets).
// A missing or invalid pair leaves the profile's native sizing untouched.
static inline NSRect iTermDropdownFrame(NSRect frame, NSRect visible, id percentages) {
    if (![percentages isKindOfClass:NSArray.class] || [percentages count] != 2 ||
        ![percentages[0] isKindOfClass:NSNumber.class] ||
        ![percentages[1] isKindOfClass:NSNumber.class] || NSIsEmptyRect(visible)) {
        return frame;
    }
    const CGFloat width = [percentages[0] doubleValue];
    const CGFloat height = [percentages[1] doubleValue];
    if (!(width >= 10 && width <= 100 && height >= 10 && height <= 100)) {
        return frame;
    }
    const CGFloat w = round(NSWidth(visible) * width / 100);
    const CGFloat h = round(NSHeight(visible) * height / 100);
    return NSMakeRect(round(NSMidX(visible) - w / 2), NSMaxY(frame) - h, w, h);
}

typedef struct {
    BOOL enabled;
    BOOL clipped;
    CGFloat radius;
    CACornerMask corners;
} iTermDropdownMaskState;

static inline void iTermDropdownMask(CALayer *layer, BOOL flipped, BOOL enabled,
                                     iTermDropdownMaskState *state) {
    if (!layer || state->enabled == enabled) {
        return;
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (enabled) {
        state->clipped = layer.masksToBounds;
        state->radius = layer.cornerRadius;
        state->corners = layer.maskedCorners;
        layer.maskedCorners = flipped ? (kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner)
                                      : (kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner);
        layer.cornerRadius = 12;
        layer.masksToBounds = YES;
    } else {
        layer.masksToBounds = state->clipped;
        layer.cornerRadius = state->radius;
        layer.maskedCorners = state->corners;
    }
    state->enabled = enabled;
    [CATransaction commit];
}
