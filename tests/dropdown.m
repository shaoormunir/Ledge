// Compile with the macOS Command Line Tools. No window server or user defaults required.
#import "../sources/TerminalView/iTermDropdown.h"
#include <assert.h>

int main(void) {
    @autoreleasepool {
        assert(iTermDropdownDuration(nil, 0.3, YES) == 0.3);
        assert(fabs(iTermDropdownDuration(nil, 0.3, NO) - 0.21) < 1e-9);
        assert(iTermDropdownDuration(@0, 0.3, YES) == 0);
        assert(iTermDropdownDuration(@0.14, 0.3, NO) == 0.14);
        for (id bad in @[ @"0.5", @(-1), @3, @(NAN) ]) {
            assert(iTermDropdownDuration(bad, 0.3, YES) == 0.3);
        }
        float point[2];
        [iTermDropdownCurve(YES) getControlPointAtIndex:2 values:point];
        assert(point[1] == 1.0f);
        [iTermDropdownCurve(NO) getControlPointAtIndex:1 values:point];
        assert(point[1] == 0.0f);

        NSRect profile = NSMakeRect(-3560, 640, 2000, 800);
        NSRect visible = NSMakeRect(-5120, 40, 5120, 1400);
        NSRect wide = iTermDropdownFrame(profile, visible, @[ @50, @60 ]);
        assert(NSEqualRects(wide, NSMakeRect(-3840, 600, 2560, 840)));
        assert(NSEqualRects(iTermDropdownFrame(profile, visible, nil), profile));
        for (id bad in @[ @"bad", @[], @[ @30 ], @[ @30, @101 ], @[ @0, @50 ], @[ @50, @"x" ] ]) {
            assert(NSEqualRects(iTermDropdownFrame(profile, visible, bad), profile));
        }
        NSRect display = NSMakeRect(-5120, 40, 5120, 1440);
        assert(NSMaxY(iTermDropdownAtTop(wide, display, 0)) == 1480);
        assert(NSMaxY(iTermDropdownAtTop(wide, display, 32)) == 1448);
        for (NSNumber *flipped in @[ @YES, @NO ]) {
            CALayer *layer = [CALayer layer];
            CALayer *parent = [CALayer layer];
            parent.geometryFlipped = flipped.boolValue;
            [parent addSublayer:layer];
            layer.frame = CGRectMake(0, 0, 200, 300);
            CABasicAnimation *show = iTermDropdownSlide(layer, YES, 0.24);
            CABasicAnimation *hide = iTermDropdownSlide(layer, NO, 0.16);
            assert([show.fromValue doubleValue] == (flipped.boolValue ? -150 : 450));
            assert([show.toValue doubleValue] == 150);
            assert([show.fromValue isEqual:hide.toValue]);
            assert([show.toValue isEqual:hide.fromValue]);
            assert(layer.position.y == 150 && layer.bounds.size.height == 300);
            layer.cornerRadius = 4;
            const CACornerMask saved = layer.maskedCorners;
            iTermDropdownMaskState state = { 0 };
            iTermDropdownMask(layer, flipped.boolValue, YES, &state);
            iTermDropdownMask(layer, flipped.boolValue, YES, &state);
            assert(layer.masksToBounds && layer.cornerRadius == 12);
            assert(layer.maskedCorners == (flipped.boolValue
                    ? (kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner)
                    : (kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner)));
            iTermDropdownMask(layer, flipped.boolValue, NO, &state);
            assert(!layer.masksToBounds && layer.maskedCorners == saved && layer.cornerRadius == 4);
        }
        puts("Dropdown sizing, motion and corner tests passed.");
    }
    return 0;
}
