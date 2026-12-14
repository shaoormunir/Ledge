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
    return opening ? [CAMediaTimingFunction functionWithControlPoints:0.28f :0.08f :0.24f :1.0f]
                   : [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn];
}

// Move the presentation layer only. The window and terminal grid stay at the
// final size and position, even if the target display has a different scale.
static NSString *const iTermDropdownSlideKey = @"iTermDropdownSlide";

static inline CABasicAnimation *iTermDropdownSlide(CALayer *layer, BOOL opening,
                                                  NSTimeInterval duration) {
    const CGFloat shown = layer.position.y;
    const CGFloat distance = CGRectGetHeight(layer.bounds);
    const CGFloat hidden = shown + (layer.superlayer.geometryFlipped ? -distance : distance);
    CALayer *presentation = [layer animationForKey:iTermDropdownSlideKey] ? layer.presentationLayer : nil;
    CABasicAnimation *slide = [CABasicAnimation animationWithKeyPath:@"position.y"];
    slide.fromValue = @(presentation ? presentation.position.y : (opening ? hidden : shown));
    slide.toValue = @(opening ? shown : hidden);
    slide.duration = duration;
    slide.timingFunction = iTermDropdownCurve(opening);
    // Keep the last frame until AppKit has hidden the window on the main thread.
    slide.fillMode = kCAFillModeBoth;
    slide.removedOnCompletion = NO;
    return slide;
}

static inline NSRect iTermDropdownAtTop(NSRect frame, NSRect display, CGFloat safeTop) {
    if (!NSIsEmptyRect(display) && !NSIsEmptyRect(frame)) {
        frame.origin.y = NSMaxY(display) - safeTop - NSHeight(frame);
    }
    return frame;
}

// Size relative to the usable area, before anchoring the upper edge.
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
