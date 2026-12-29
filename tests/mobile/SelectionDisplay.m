#import <UIKit/UIKit.h>
#include <assert.h>
#include <stdio.h>

@interface SelectionDelegate : NSObject <UITextSelectionDisplayInteractionDelegate>
@end
@implementation SelectionDelegate
@end

@interface SampleRect : UITextSelectionRect
@end
@implementation SampleRect
@end

@interface Replacement : UIView <UITextCursorView, UITextSelectionHighlightView, UITextSelectionHandleView>
@end
@implementation Replacement
@synthesize blinking, selectionRects, direction, customShape;
- (void)resetBlinkAnimation {}
- (BOOL)isVertical { return YES; }
- (CGRect)preferredFrameForRect:(CGRect)rect { return rect; }
@end

static void checkViews(UITextSelectionDisplayInteraction *display) {
    UIView<UITextCursorView> *cursor = display.cursorView;
    UIView<UITextSelectionHighlightView> *highlight = display.highlightView;
    NSArray<UIView<UITextSelectionHandleView> *> *handles = display.handleViews;
    assert(cursor && cursor == display.cursorView && !cursor.blinking);
    assert([cursor conformsToProtocol:@protocol(UITextCursorView)]);
    cursor.blinking = YES;
    assert(display.cursorView.blinking);
    [cursor resetBlinkAnimation];

    assert(highlight && highlight == display.highlightView && highlight.selectionRects);
    assert([highlight conformsToProtocol:@protocol(UITextSelectionHighlightView)]);
    assert(!highlight.selectionRects.count);
    UITextSelectionRect *rect = [SampleRect new];
    highlight.selectionRects = @[rect];
    assert(display.highlightView.selectionRects.firstObject == rect);

    assert(handles.count == 2 && handles[0] != handles[1]);
    assert(handles[0].direction == NSDirectionalRectEdgeLeading);
    assert(handles[1].direction == NSDirectionalRectEdgeTrailing);
    for (UIView<UITextSelectionHandleView> *handle in handles) {
        assert([handle conformsToProtocol:@protocol(UITextSelectionHandleView)]);
        assert(handle.vertical && !handle.customShape);
        handle.direction = NSDirectionalRectEdgeTop;
        assert(handle.direction == NSDirectionalRectEdgeTop && !handle.vertical);
        UIBezierPath *path = [UIBezierPath bezierPath];
        handle.customShape = path;
        assert(handle.customShape == path);
        handle.customShape = nil;
        CGRect frame = [handle preferredFrameForRect:CGRectMake(1, 2, 3, 4)];
        assert(frame.origin.x == 1 && frame.origin.y == 2 && frame.size.width == 3 && frame.size.height == 4);
    }

    Replacement *caret = [Replacement new], *tint = [Replacement new];
    Replacement *leading = [Replacement new], *trailing = [Replacement new];
    leading.direction = NSDirectionalRectEdgeLeading;
    trailing.direction = NSDirectionalRectEdgeTrailing;
    display.cursorView = caret;
    display.highlightView = tint;
    display.handleViews = @[leading, trailing];
    assert([display respondsToSelector:@selector(setNeedsSelectionUpdate)]);
    assert([display respondsToSelector:@selector(layoutManagedSubviews)]);
    [display setNeedsSelectionUpdate];
    [display layoutManagedSubviews];
    assert(display.cursorView == caret && display.highlightView == tint);
    assert(display.handleViews.count == 2);
    assert(display.handleViews[0] == leading && display.handleViews[1] == trailing);
}

int main(void) {
    @autoreleasepool {
        UITextSelectionDisplayInteraction *display;
        __weak UITextView *weakInput;
        __weak SelectionDelegate *weakDelegate;
        @autoreleasepool {
            UITextView *input = [UITextView new];
            SelectionDelegate *delegate = [SelectionDelegate new];
            weakInput = input;
            weakDelegate = delegate;
            for (id item in input.interactions)
                assert(![item isKindOfClass:UITextSelectionDisplayInteraction.class]);

            display = [[UITextSelectionDisplayInteraction alloc] initWithTextInput:input delegate:delegate];
            assert(display && display.textInput == input && display.delegate == delegate);
            assert(!display.view && !display.activated);
            assert(display.cursorView && display.highlightView && display.handleViews.count == 2);

            UIView *host = [UIView new];
            [host addInteraction:display];
            assert(display.view == host && [host.interactions containsObject:display]);
            display.activated = YES;
            assert(display.activated);
            checkViews(display);
            display.activated = NO;
            assert(!display.activated);
            [host removeInteraction:display];
            assert(!display.view && ![host.interactions containsObject:display]);

            [display willMoveToView:host];
            [display didMoveToView:host];
            assert(display.view == host);
        }
        assert(!weakInput && !weakDelegate);
        assert(!display.textInput && !display.delegate && !display.view);
        puts("Selection display passed");
    }
    return 0;
}
