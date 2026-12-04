#ifndef PUDU_IOS_CONTROLS_H
#define PUDU_IOS_CONTROLS_H

/* The platform controls of the iOS host: one factory per control kind, the
   setters each kind accepts, and what a self-test does to a kind and reads
   back. Controls report input by queueing events; nothing here reads the
   view stream. */
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#include <stdint.h>
#include "pudu_ios_events.h"
#include "pudu_ios_layout.h"
#include "pudu_ios_list.h"
#include "pudu_ios_theme.h"

/* A toggle: its title beside the platform switch. */
@interface PuduToggle : UIStackView
@property (strong, nonatomic) UILabel *title;
@property (strong, nonatomic) UISwitch *control;
@end
@implementation PuduToggle
@end

/* The most UTF-16 units a text control holds, set by INPUT_MODE; absent means
   no limit. Kept on the view so recycled and replaced nodes carry no stale
   limit. */
static char pudu_limit_key;

static void pudu_set_limit(UIView *view, uint32_t limit) {
  objc_setAssociatedObject(view, &pudu_limit_key, limit > 0 ? @(limit) : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

/* `text` cut to the control's limit at a composed-character boundary, so a
   surrogate pair or combining sequence is never split. While an input method
   is composing (`composing`), the text is left whole until it commits. */
static NSString *pudu_limited(UIView *view, NSString *text, BOOL composing) {
  NSNumber *limit = objc_getAssociatedObject(view, &pudu_limit_key);
  if (limit == nil || composing || text.length <= limit.unsignedIntegerValue) return text;
  NSUInteger most = limit.unsignedIntegerValue;
  NSRange last = [text rangeOfComposedCharacterSequenceAtIndex:most];
  return [text substringToIndex:last.location];
}

@interface PuduTarget : NSObject
- (void)tapped:(UIButton *)sender;
- (void)edited:(UITextField *)sender;
- (void)submitted:(UITextField *)sender;
- (void)focused:(UITextField *)sender;
- (void)switched:(UISwitch *)sender;
@end
@implementation PuduTarget
- (void)tapped:(UIButton *)sender { pudu_queue(PUDU_UI_TAPPED, sender.tag, nil, 0); }
- (void)focused:(UITextField *)sender { pudu_focus_field(sender); }
- (void)edited:(UITextField *)sender {
  NSString *kept = pudu_limited(sender, sender.text, sender.markedTextRange != nil);
  if (kept.length != sender.text.length) sender.text = kept;
  pudu_queue(PUDU_UI_CHANGED, sender.tag, kept, 0);
}
- (void)submitted:(UITextField *)sender { pudu_queue(PUDU_UI_SUBMITTED, sender.tag, sender.text, 0); }
- (void)switched:(UISwitch *)sender { pudu_queue(sender.on ? PUDU_UI_SWITCHED_ON : PUDU_UI_SWITCHED_OFF, sender.tag, nil, 0); }
@end
static PuduTarget *pudu_target;

/* Factories: one control per kind. */
static UIView *pudu_make_label(void) {
  UILabel *label = [UILabel new];
  label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle1];
  label.adjustsFontForContentSizeCategory = YES;
  label.numberOfLines = 0;
  label.lineBreakMode = NSLineBreakByWordWrapping;
  return label;
}

static UIView *pudu_make_button(void) {
  UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
  [button addTarget:pudu_target action:@selector(tapped:) forControlEvents:UIControlEventTouchUpInside];
  return button;
}

static UIStackView *pudu_make_group(UILayoutConstraintAxis axis, CGFloat spacing) {
  UIStackView *group = [UIStackView new];
  group.axis = axis;
  group.alignment = UIStackViewAlignmentCenter;
  group.spacing = spacing;
  return group;
}

static UIView *pudu_make_column(void) { return pudu_make_group(UILayoutConstraintAxisVertical, 16); }
static UIView *pudu_make_row(void) { return pudu_make_group(UILayoutConstraintAxisHorizontal, 12); }

static UIView *pudu_make_field(void) {
  UITextField *field = [UITextField new];
  field.borderStyle = UITextBorderStyleRoundedRect;
  [field.widthAnchor constraintGreaterThanOrEqualToConstant:220].active = YES;
  [field addTarget:pudu_target action:@selector(focused:) forControlEvents:UIControlEventEditingDidBegin];
  [field addTarget:pudu_target action:@selector(edited:) forControlEvents:UIControlEventEditingChanged];
  [field addTarget:pudu_target action:@selector(submitted:) forControlEvents:UIControlEventEditingDidEndOnExit];
  return field;
}

static UIView *pudu_make_list(void) {
  return pudu_list_make(^(NSInteger tag, uint32_t visible) { pudu_queue(PUDU_UI_REACHED, tag, nil, visible); });
}

static UIView *pudu_make_toggle(void) {
  PuduToggle *toggle = [PuduToggle new];
  toggle.axis = UILayoutConstraintAxisHorizontal;
  toggle.spacing = 8;
  toggle.title = [UILabel new];
  toggle.control = [UISwitch new];
  [toggle.control addTarget:pudu_target action:@selector(switched:) forControlEvents:UIControlEventValueChanged];
  [toggle addArrangedSubview:toggle.title];
  [toggle addArrangedSubview:toggle.control];
  return toggle;
}

/* Setters a kind accepts; a kind without one refuses that instruction. */
static void pudu_label_text(UIView *view, NSString *text) { ((UILabel *)view).text = text; }
static void pudu_button_text(UIView *view, NSString *text) { [(UIButton *)view setTitle:text forState:UIControlStateNormal]; }

/* A field already showing the text is left alone, so typing keeps its place. */
static void pudu_field_text(UIView *view, NSString *text) {
  UITextField *field = (UITextField *)view;
  if (![field.text isEqualToString:text]) field.text = text;
}

static void pudu_field_hint(UIView *view, NSString *hint) { ((UITextField *)view).placeholder = hint; }
static void pudu_toggle_text(UIView *view, NSString *text) { ((PuduToggle *)view).title.text = text; }
static void pudu_toggle_state(UIView *view, uint32_t state) { ((PuduToggle *)view).control.on = state != 0; }
static UIView *pudu_toggle_control(UIView *view) { return ((PuduToggle *)view).control; }
static void pudu_toggle_paint(UIView *view, UIColor *color) { pudu_label_paint(((PuduToggle *)view).title, color); }
static void pudu_toggle_style(UIView *view, UIFont *font) { pudu_label_style(((PuduToggle *)view).title, font); }
static UIView *pudu_itself(UIView *view) { return view; }
static UIStackView *pudu_direct_stack(UIView *view) { return (UIStackView *)view; }
/* What a self-test does to a kind, and what a kind reports afterward. */
static void pudu_field_fill(UIView *view, NSString *text) {
  ((UITextField *)view).text = text;
  [(UITextField *)view sendActionsForControlEvents:UIControlEventEditingChanged];
}

static void pudu_toggle_fill(UIView *view, NSString *text) {
  (void)text;
  ((PuduToggle *)view).control.on = YES;
  [((PuduToggle *)view).control sendActionsForControlEvents:UIControlEventValueChanged];
}

static void pudu_button_press(UIView *view) { [(UIButton *)view sendActionsForControlEvents:UIControlEventTouchUpInside]; }
static NSString *pudu_label_shown(UIView *view) { return ((UILabel *)view).text; }

/* Native 2D vector drawing surface backed by CoreGraphics/Metal (0 KB deps). */
@interface PuduCanvasView : UIView {
  uint32_t *_ops;
  uint32_t _count;
}
- (void)setOps:(const uint32_t *)ops count:(uint32_t)count;
@end
@implementation PuduCanvasView
- (void)dealloc { free(_ops); }
- (void)setOps:(const uint32_t *)ops count:(uint32_t)count {
  free(_ops);
  _ops = NULL;
  _count = 0;
  if (count > 0) {
    _ops = (uint32_t *)malloc((size_t)count * sizeof(uint32_t));
    if (_ops == NULL) abort();
    memcpy(_ops, ops, (size_t)count * sizeof(uint32_t));
    _count = count;
  }
  [self setNeedsDisplay];
}
static inline void pudu_cg_color(CGContextRef ctx, uint32_t rgba, BOOL fill) {
  CGFloat r = (rgba & 0xff) / 255.0, g = ((rgba >> 8) & 0xff) / 255.0;
  CGFloat b = ((rgba >> 16) & 0xff) / 255.0, a = ((rgba >> 24) & 0xff) / 255.0;
  if (fill) CGContextSetRGBFillColor(ctx, r, g, b, a);
  else CGContextSetRGBStrokeColor(ctx, r, g, b, a);
}
- (void)drawRect:(CGRect)rect {
  (void)rect;
  CGContextRef ctx = UIGraphicsGetCurrentContext();
  if (ctx == NULL || _ops == NULL) return;
  uint32_t i = 0;
  while (i < _count) {
    uint32_t op = _ops[i++];
    if (op == 1 && i + 1 <= _count) {
      pudu_cg_color(ctx, _ops[i++], YES);
      CGContextFillRect(ctx, self.bounds);
    } else if (op == 2 && i + 5 <= _count) {
      pudu_cg_color(ctx, _ops[i], YES);
      CGRect r = CGRectMake((int32_t)_ops[i + 1] / 1000.0, (int32_t)_ops[i + 2] / 1000.0,
                            _ops[i + 3] / 1000.0, _ops[i + 4] / 1000.0);
      CGContextFillRect(ctx, r);
      i += 5;
    } else if (op == 3 && i + 6 <= _count) {
      pudu_cg_color(ctx, _ops[i], YES);
      CGRect r = CGRectMake((int32_t)_ops[i + 1] / 1000.0, (int32_t)_ops[i + 2] / 1000.0,
                            _ops[i + 3] / 1000.0, _ops[i + 4] / 1000.0);
      UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:r cornerRadius:_ops[i + 5] / 1000.0];
      CGContextAddPath(ctx, p.CGPath);
      CGContextFillPath(ctx);
      i += 6;
    } else if (op == 4 && i + 4 <= _count) {
      pudu_cg_color(ctx, _ops[i], YES);
      CGFloat cx = (int32_t)_ops[i + 1] / 1000.0, cy = (int32_t)_ops[i + 2] / 1000.0, rad = _ops[i + 3] / 1000.0;
      CGContextFillEllipseInRect(ctx, CGRectMake(cx - rad, cy - rad, rad * 2.0, rad * 2.0));
      i += 4;
    } else if (op == 5 && i + 6 <= _count) {
      pudu_cg_color(ctx, _ops[i], NO);
      CGContextSetLineWidth(ctx, _ops[i + 5] / 1000.0);
      CGContextSetLineCap(ctx, kCGLineCapRound);
      CGContextMoveToPoint(ctx, (int32_t)_ops[i + 1] / 1000.0, (int32_t)_ops[i + 2] / 1000.0);
      CGContextAddLineToPoint(ctx, (int32_t)_ops[i + 3] / 1000.0, (int32_t)_ops[i + 4] / 1000.0);
      CGContextStrokePath(ctx);
      i += 6;
    } else if (op == 6 && i + 7 <= _count) {
      pudu_cg_color(ctx, _ops[i], NO);
      CGFloat cx = (int32_t)_ops[i + 1] / 1000.0, cy = (int32_t)_ops[i + 2] / 1000.0, rad = _ops[i + 3] / 1000.0;
      CGFloat start = ((int32_t)_ops[i + 4] / 1000.0) * (M_PI / 180.0);
      CGFloat sweep = ((int32_t)_ops[i + 5] / 1000.0) * (M_PI / 180.0);
      CGContextSetLineWidth(ctx, _ops[i + 6] / 1000.0);
      CGContextSetLineCap(ctx, kCGLineCapRound);
      CGContextAddArc(ctx, cx, cy, rad, start, start + sweep, sweep < 0.0 ? 1 : 0);
      CGContextStrokePath(ctx);
      i += 7;
    } else {
      break;
    }
  }
}
@end

static UIView *pudu_make_canvas(void) {
  PuduCanvasView *view = [[PuduCanvasView alloc] initWithFrame:CGRectZero];
  view.backgroundColor = UIColor.clearColor;
  view.opaque = NO;
  return view;
}

#endif
