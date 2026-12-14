/* The iOS host of a Pudu Native application: layered C11 arena + frame-cycle
   commit engine. It starts the program on the first main run-loop turn after
   UIKit launch, applies each commit's view stream inside a coalesced
   CATransaction against a flat contiguous C node arena (zero NSNumber boxing),
   and hands events back through an O(1) C ring buffer.
   Nothing here calls into Pudu; Pudu calls the functions below. */
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include "pudu_program.h"
#include "pudu_ios_stream.h"
#include "pudu_ios_layout.h"
#include "pudu_ios_theme.h"
#include "pudu_ios_events.h"
#include "pudu_ios_list.h"
#include "pudu_ios_controls.h"
#include "pudu_ios_material.h"
#include "pudu_ios_gesture.h"
#include "pudu_ios_feedback.h"
#include "pudu_ios_access.h"
#include "pudu_ios_scene.h"
#include "pudu_ios_motion.h"
#include "pudu_ios_nodes.h"
#include "pudu_ios_kinds.h"
#include "pudu_ios_navigation.h"
#include "pudu_ios_tabs.h"
#include "pudu_ios_refresh.h"
#include "pudu_ios_fetch.h"
#include "pudu_ios_system.h"
#include "pudu_ios_secure.h"
#include "pudu_ios_essentials.h"
#include "pudu_ios_platform.h"
#include "pudu_ios_permission.h"
#include "pudu_ios_storage.h"
#include "pudu_ios_device.h"
#include "pudu_ios_location.h"
#include "pudu_ios_notify.h"
#include "pudu_ios_media.h"
#include "pudu_ios_pick.h"
#include "pudu_ios_compose.h"
#include "pudu_ios_scan.h"
#include "pudu_ios_surface.h"
#include "pudu_ios_extended.h"
#include "pudu_ios_tools.h"
#include "pudu_ios_hardware.h"
#include "pudu_ios_commerce.h"
#include "pudu_ios_wave6.h"
#include "pudu_ios_services.h"
#include "pudu_ios_plugin.h"
#include "pudu_ios_capability_test.h"

static UIView *pudu_surface;
static UIView *pudu_shown_root;
static UILayoutGuide *pudu_available;
static UIFont *pudu_cached_fonts[PUDU_STYLES];
static double pudu_main_started_ms;
static double pudu_did_finish_ms;
static double pudu_program_started_ms;
static double pudu_first_frame_ms = -1;
static uint32_t pudu_steady_commits;
static double pudu_steady_sum_ms;
static double pudu_steady_max_ms;

static void pudu_invalidate_fonts(void) {
  for (uint32_t i = 0; i < PUDU_STYLES; i++) pudu_cached_fonts[i] = nil;
}

/* Paints a node with its COLOR role, or with Ink when its kind is inked. */
static void pudu_paint(uint32_t node) {
  const pudu_kind *kind = pudu_node_kind(node);
  uint32_t role = pudu_arena[node].paint;
  if (kind->paint == NULL || (role == PUDU_ROLE_DEFAULT && !kind->inked)) return;
  kind->paint(pudu_node_view(node), pudu_roles[role == PUDU_ROLE_DEFAULT ? PUDU_ROLE_INK : role]);
}

/* Instruction handlers, one per code. */
static void pudu_do_create(pudu_reader *reader) {
  uint32_t node = pudu_word(reader);
  uint32_t kind = pudu_word(reader);
  const pudu_kind *made = pudu_kind_of(kind);
  pudu_arena_set(node, made->make(), kind);
  pudu_paint(node);
}

static void pudu_do_text(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  pudu_node_slot *slot = &pudu_arena[node];
  const pudu_kind *kind = &pudu_kind_table[slot->kind];
  if (kind->text == NULL) pudu_stream_defect("set text on a node that shows none:", node);
  uint32_t count = pudu_word(reader);
  if (reader->at + count > reader->length) pudu_stream_defect("ended inside text of length", count);
  const uint8_t *raw = reader->bytes + reader->at;
  reader->at += count;
  BOOL editable = slot->kind == PUDU_UI_FIELD || slot->kind == PUDU_UI_TEXT_AREA || slot->kind == PUDU_UI_SEARCH;
  if (!editable) {
    uint64_t hash = pudu_fnv1a(raw, count);
    if ((slot->flags & PUDU_SLOT_HAS_TEXT) && slot->text_len == count && slot->text_hash == hash) return;
    slot->text_len = count;
    slot->text_hash = hash;
    slot->flags |= PUDU_SLOT_HAS_TEXT;
  }
  NSString *text = [[NSString alloc] initWithBytes:raw length:count encoding:NSUTF8StringEncoding];
  kind->text(pudu_node_view(node), text);
}

static void pudu_do_hint(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  NSString *hint = pudu_text(reader);
  if (pudu_node_kind(node)->hint == NULL) pudu_stream_defect("set a hint on a node that takes none:", node);
  pudu_node_kind(node)->hint(pudu_node_view(node), hint);
}

static void pudu_do_state(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t state = pudu_word(reader);
  const pudu_kind *kind = pudu_node_kind(node);
  if (kind->state == NULL) pudu_stream_defect("set state on a node that has none:", node);
  kind->state(pudu_node_view(node), state);
}

static void pudu_do_name(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  pudu_node_kind(node)->control(pudu_node_view(node)).accessibilityLabel = pudu_text(reader);
}

static void pudu_do_tag(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  NSInteger tag = (NSInteger)pudu_word(reader);
  UIView *view = pudu_node_view(node);
  view.tag = tag;
  pudu_node_kind(node)->control(view).tag = tag;
}

/* The group a placement names, refused when its node holds nothing. */
static UIStackView *pudu_group(pudu_reader *reader) {
  uint32_t parent = pudu_node_id(reader);
  const pudu_kind *kind = pudu_node_kind(parent);
  if (kind->children == NULL) pudu_stream_defect("placed a child in a node that holds nothing:", parent);
  return kind->children(pudu_node_view(parent));
}

static void pudu_do_append(pudu_reader *reader) {
  UIStackView *group = pudu_group(reader);
  [group addArrangedSubview:pudu_node_view(pudu_node_id(reader))];
  pudu_motion_touch(group);
}

/* INSERT and MOVE: places a child at an index of its group, refused past
   the group's end. */
static void pudu_place(pudu_reader *reader) {
  UIStackView *group = pudu_group(reader);
  UIView *child = pudu_node_view(pudu_node_id(reader));
  uint32_t index = pudu_word(reader);
  if (index > group.arrangedSubviews.count) pudu_stream_defect("placed a child past the end of its group at", index);
  /* An arranged child already in the group moves to the index. */
  [group insertArrangedSubview:child atIndex:index];
  pudu_motion_touch(group);
}

/* Detaches a subtree and forgets every node it lists, so a later CREATE may
   reuse those ids. */
static void pudu_do_remove(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t count = pudu_word(reader);
  UIView *view = pudu_node_view(node);
  pudu_motion_touch(view.superview);
  pudu_list_forget(view);
  [view removeFromSuperview];
  for (uint32_t i = 0; i < count; i++) {
    uint32_t gone = pudu_node_id(reader);
    pudu_arena_clear(gone);
  }
}

static void pudu_do_root(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  UIView *root = pudu_node_view(node);
  [pudu_shown_root removeFromSuperview];
  pudu_shown_root = root;
  root.translatesAutoresizingMaskIntoConstraints = NO;
  [pudu_surface addSubview:root];
  pudu_place_root(root, pudu_available, pudu_node_scrolls(node));
}

static void pudu_do_reset(pudu_reader *reader) {
  (void)reader;
  [pudu_shown_root removeFromSuperview];
  pudu_shown_root = nil;
  pudu_arena_reset();
}

/* Replaces every role's tone, then repaints the surface, the tint and every
   shown node; the colors resolve per appearance at draw time. */
static void pudu_do_theme(pudu_reader *reader) {
  uint32_t count = pudu_word(reader);
  if (count != PUDU_ROLES) pudu_stream_defect("set a theme with role count", count);
  for (uint32_t role = 0; role < PUDU_ROLES; role++) {
    uint32_t tone = pudu_word(reader);
    uint32_t light = pudu_word(reader);
    uint32_t dark = pudu_word(reader);
    if (tone > PUDU_TONE_FIXED) pudu_stream_defect("used unknown tone kind", tone);
    pudu_roles[role] = tone == PUDU_TONE_FIXED ? pudu_fixed_tone(light, dark) : pudu_platform_roles[role];
  }
  pudu_surface.backgroundColor = pudu_roles[PUDU_ROLE_SURFACE];
  pudu_surface.window.tintColor = pudu_roles[PUDU_ROLE_ACCENT];
  for (uint32_t node = 0; node < pudu_arena_high; node++) {
    if (pudu_arena[node].view != NULL) pudu_paint(node);
  }
}

static void pudu_do_appearance(pudu_reader *reader) {
  uint32_t code = pudu_word(reader);
  if (code >= PUDU_APPEARANCES) pudu_stream_defect("asked for unknown appearance", code);
  pudu_surface.window.overrideUserInterfaceStyle = pudu_interface_styles[code];
}

static void pudu_do_style(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t code = pudu_word(reader);
  UIFontTextStyle style = pudu_text_style(code);
  if (style == nil) pudu_stream_defect("used unknown text style on node", node);
  const pudu_kind *kind = pudu_node_kind(node);
  if (kind->style == NULL) pudu_stream_defect("styled a node that shows no text:", node);
  if (pudu_arena[node].style_code == code) return;
  pudu_arena[node].style_code = code;
  if (pudu_cached_fonts[code] == nil) pudu_cached_fonts[code] = [UIFont preferredFontForTextStyle:style];
  kind->style(pudu_node_view(node), pudu_cached_fonts[code]);
}

static void pudu_do_color(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t role = pudu_word(reader);
  if (role >= PUDU_ROLES) pudu_stream_defect("used unknown color role", role);
  if (pudu_node_kind(node)->paint == NULL) pudu_stream_defect("colored a node that shows no text:", node);
  if (pudu_arena[node].paint == role) return;
  pudu_arena[node].paint = role;
  pudu_paint(node);
}

/* The list a RANGE or COLUMNS names, refused for any other kind. */
static UIView *pudu_list_node(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  if (pudu_arena[node].kind != PUDU_UI_LIST) pudu_stream_defect("shaped a node that is not a list:", node);
  return pudu_node_view(node);
}

/* RANGE: total, then first. Arguments are read in stream order. */
static void pudu_do_range(pudu_reader *reader) {
  UIView *list = pudu_list_node(reader);
  uint32_t total = pudu_word(reader);
  pudu_list_range(list, total, pudu_word(reader));
}
static void pudu_do_columns(pudu_reader *reader) {
  UIView *list = pudu_list_node(reader);
  uint32_t columns = pudu_word(reader);
  if (columns == 0) pudu_stream_defect("laid a list in zero columns:", 0);
  pudu_list_columns(list, columns);
}

/* MATERIAL: the system material behind a material node. */
static void pudu_do_material(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t code = pudu_word(reader);
  if (pudu_arena[node].kind != PUDU_UI_MATERIAL) pudu_stream_defect("set a material on a node that is not one:", node);
  if (!pudu_material_set(pudu_node_view(node), code)) pudu_stream_defect("used unknown material", code);
}

/* A text field inside an instruction, read where it stands. */
static NSArray<NSArray *> *pudu_choices(pudu_reader *reader) {
  uint32_t count = pudu_word(reader);
  NSMutableArray<NSArray *> *choices = [NSMutableArray arrayWithCapacity:count];
  for (uint32_t i = 0; i < count; i++) {
    uint32_t role = pudu_word(reader);
    [choices addObject:@[ @(role), pudu_text(reader) ]];
  }
  return choices;
}

static inline UIView *pudu_control_of(uint32_t node) { return pudu_node_kind(node)->control(pudu_node_view(node)); }

static void pudu_do_gestures(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t tag = pudu_word(reader);
  uint32_t mask = pudu_word(reader);
  if (mask >= 32) pudu_stream_defect("used unknown gestures", mask);
  pudu_gestures_attach(pudu_control_of(node), tag, mask);
}

static void pudu_do_hit_slop(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t top = pudu_word(reader), right = pudu_word(reader), bottom = pudu_word(reader), left = pudu_word(reader);
  pudu_hit_slop_set(pudu_node_view(node), top, right, bottom, left);
}

static void pudu_do_prefetch_image(pudu_reader *reader) {
  pudu_image_prefetch(pudu_text(reader));
}

static void pudu_do_image_tint(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t rgba = pudu_word(reader);
  pudu_image_tint(pudu_node_view(node), rgba);
}

static void pudu_do_alert(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t style = pudu_word(reader);
  NSString *title = pudu_text(reader);
  NSString *message = pudu_text(reader);
  if (!pudu_alert_show(tag, style, title, message, pudu_choices(reader))) pudu_stream_defect("showed an alert with an unknown style or role, tag", tag);
}

static void pudu_do_haptic(pudu_reader *reader) {
  uint32_t code = pudu_word(reader);
  if (!pudu_haptic_play(code)) pudu_stream_defect("played unknown haptic", code);
}

static void pudu_do_traits(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t mask = pudu_word(reader);
  if (mask >= (1u << PUDU_TRAITS)) pudu_stream_defect("used unknown accessibility traits", mask);
  pudu_control_of(node).accessibilityTraits = pudu_traits_of(mask);
}

static void pudu_do_access_hint(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  pudu_control_of(node).accessibilityHint = pudu_text(reader);
}

static void pudu_do_access_value(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  pudu_control_of(node).accessibilityValue = pudu_text(reader);
}

static void pudu_do_menu(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t tag = pudu_word(reader);
  NSArray<NSArray *> *choices = pudu_choices(reader);
  for (NSArray *choice in choices) {
    if ([choice[0] unsignedIntValue] >= PUDU_ROLES_KNOWN) pudu_stream_defect("gave a menu item an unknown role, node", node);
  }
  pudu_menu_attach(pudu_control_of(node), tag, choices);
}

static void pudu_do_actions(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t tag = pudu_word(reader);
  uint32_t count = pudu_word(reader);
  NSMutableArray<NSString *> *names = [NSMutableArray arrayWithCapacity:count];
  for (uint32_t i = 0; i < count; i++) [names addObject:pudu_text(reader)];
  pudu_actions_attach(pudu_control_of(node), tag, names);
}

static void pudu_do_animate(pudu_reader *reader) {
  UIStackView *group = pudu_group(reader);
  pudu_motion_mark(group, pudu_word(reader) != 0);
}

static void pudu_do_frame(pudu_reader *reader) {
  uint32_t active = pudu_word(reader);
  uint32_t preferredHz = pudu_word(reader);
  if (active > 1) pudu_stream_defect("set frame pacing active flag to", active);
  if (preferredHz > 240) pudu_stream_defect("set frame pacing refresh rate to", preferredHz);
  pudu_frame_set(active != 0, preferredHz);
}

/* TRANSFORM: GPU-composited layer matrix (milli-points, milli-scale, milli-degrees). */
static void pudu_do_transform(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  CGFloat tx = (CGFloat)(int32_t)pudu_word(reader) / 1000.0;
  CGFloat ty = (CGFloat)(int32_t)pudu_word(reader) / 1000.0;
  CGFloat sx = (CGFloat)(int32_t)pudu_word(reader) / 1000.0;
  CGFloat sy = (CGFloat)(int32_t)pudu_word(reader) / 1000.0;
  CGFloat rotRad = ((CGFloat)(int32_t)pudu_word(reader) / 1000.0) * (M_PI / 180.0);
  CGAffineTransform m = CGAffineTransformMakeTranslation(tx, ty);
  if (rotRad != 0.0) m = CGAffineTransformRotate(m, rotRad);
  if (sx != 1.0 || sy != 1.0) m = CGAffineTransformScale(m, sx, sy);
  ((UIView *)pudu_node_view(node)).transform = m;
}

/* OPACITY: GPU-composited layer alpha in permille (0..1000). */
static void pudu_do_opacity(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t permille = pudu_word(reader);
  if (permille > 1000) pudu_stream_defect("set opacity above 1000 permille:", permille);
  ((UIView *)pudu_node_view(node)).alpha = (CGFloat)permille / 1000.0;
}

/* BOX: native card/pill/surface styling via CALayer continuous squircles,
   borders, drop shadow, and stack layoutMargins. */
static void pudu_do_box(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t bgRgba = pudu_word(reader);
  CGFloat radius = (CGFloat)pudu_word(reader) / 1000.0;
  CGFloat borderWidth = (CGFloat)pudu_word(reader) / 1000.0;
  uint32_t borderRgba = pudu_word(reader);
  CGFloat padH = (CGFloat)pudu_word(reader) / 1000.0;
  CGFloat padV = (CGFloat)pudu_word(reader) / 1000.0;
  CGFloat elevation = (CGFloat)pudu_word(reader) / 1000.0;
  UIView *view = pudu_node_view(node);
  view.backgroundColor = bgRgba != 0 ? pudu_packed_color(bgRgba) : UIColor.clearColor;
  view.layer.cornerRadius = radius;
  view.layer.cornerCurve = kCACornerCurveContinuous;
  view.layer.borderWidth = borderWidth;
  view.layer.borderColor = borderWidth > 0.0 ? pudu_packed_color(borderRgba).CGColor : NULL;
  if (elevation > 0.0) {
    view.layer.masksToBounds = NO;
    view.layer.shadowColor = UIColor.blackColor.CGColor;
    view.layer.shadowOpacity = 0.16f;
    view.layer.shadowRadius = elevation;
    view.layer.shadowOffset = CGSizeMake(0.0, elevation * 0.5);
  } else {
    view.layer.shadowOpacity = 0.0f;
    view.layer.masksToBounds = radius > 0.0;
  }
  if (pudu_node_kind(node)->children != NULL && (padH > 0.0 || padV > 0.0)) {
    UIStackView *stack = pudu_node_kind(node)->children(view);
    stack.layoutMarginsRelativeArrangement = YES;
    stack.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(padV, padH, padV, padH);
  }
}

static const char pudu_width_constraint_key = 0;
static const char pudu_height_constraint_key = 0;

static void pudu_apply_dim(UIView *view, NSLayoutDimension *anchor, const void *key, CGFloat pts) {
  NSLayoutConstraint *existing = objc_getAssociatedObject(view, key);
  if (pts <= 0.0) {
    existing.active = NO;
    objc_setAssociatedObject(view, key, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return;
  }
  if (existing != nil) {
    existing.constant = pts;
    existing.active = YES;
  } else {
    NSLayoutConstraint *made = [anchor constraintEqualToConstant:pts];
    made.active = YES;
    objc_setAssociatedObject(view, key, made, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  }
}

/* LAYOUT: deterministic sizing, stack spacing/alignment/distribution, and visibility. */
static void pudu_do_layout(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  CGFloat width = (CGFloat)pudu_word(reader) / 1000.0;
  CGFloat height = (CGFloat)pudu_word(reader) / 1000.0;
  CGFloat spacing = (CGFloat)pudu_word(reader) / 1000.0;
  uint32_t align = pudu_word(reader);
  uint32_t dist = pudu_word(reader);
  uint32_t hidden = pudu_word(reader);
  if (align > 4) pudu_stream_defect("used unknown layout alignment code", align);
  if (dist > 2) pudu_stream_defect("used unknown layout distribution code", dist);
  if (hidden > 1) pudu_stream_defect("set layout hidden flag to", hidden);
  UIView *view = pudu_node_view(node);
  view.hidden = hidden != 0;
  pudu_apply_dim(view, view.widthAnchor, &pudu_width_constraint_key, width);
  pudu_apply_dim(view, view.heightAnchor, &pudu_height_constraint_key, height);
  if (pudu_node_kind(node)->children != NULL) {
    UIStackView *stack = pudu_node_kind(node)->children(view);
    stack.spacing = spacing;
    if (align == 1) stack.alignment = UIStackViewAlignmentLeading;
    else if (align == 2) stack.alignment = UIStackViewAlignmentCenter;
    else if (align == 3) stack.alignment = UIStackViewAlignmentTrailing;
    else if (align == 4) stack.alignment = UIStackViewAlignmentFill;
    if (dist == 0) stack.distribution = UIStackViewDistributionFill;
    else if (dist == 1) stack.distribution = UIStackViewDistributionFillEqually;
    else if (dist == 2) stack.distribution = UIStackViewDistributionEqualSpacing;
  }
}

static void pudu_do_draw(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t count = pudu_word(reader);
  if (pudu_arena[node].kind != PUDU_UI_CANVAS) pudu_stream_defect("drew on a node that is not a canvas:", node);
  if (reader->at + (uint64_t)count * 4 > reader->length) pudu_stream_defect("ended inside canvas draw list of words", count);
  uint32_t *ops = count > 0 ? (uint32_t *)malloc((size_t)count * sizeof(uint32_t)) : NULL;
  if (count > 0 && ops == NULL) abort();
  for (uint32_t i = 0; i < count; i++) ops[i] = pudu_word(reader);
  [(PuduCanvasView *)pudu_node_view(node) setOps:ops count:count];
  free(ops);
}

static void pudu_do_focus(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t on = pudu_word(reader);
  if (on > 1) pudu_stream_defect("set focus flag to", on);
  UIView *control = pudu_control_of(node);
  if (on != 0) [control becomeFirstResponder];
  else [control resignFirstResponder];
}

static void pudu_do_scroll_to(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t target = pudu_word(reader);
  uint32_t animated = pudu_word(reader);
  if (!pudu_node_scrolls(node)) pudu_stream_defect("scrolled a node that does not scroll:", node);
  if (animated > 1) pudu_stream_defect("set scroll animated flag to", animated);
  uint32_t kind = pudu_arena[node].kind;
  if (kind == PUDU_UI_LIST) {
    PuduList *list = (PuduList *)pudu_node_view(node);
    if (list.total > 0) {
      uint32_t idx = target >= list.total ? list.total - 1 : target;
      [list scrollToItemAtIndexPath:[NSIndexPath indexPathForItem:idx inSection:0]
                   atScrollPosition:UICollectionViewScrollPositionTop
                           animated:animated != 0];
    }
  } else {
    UIScrollView *scroll = (UIScrollView *)pudu_node_view(node);
    CGFloat top = scroll.contentInset.top;
    CGFloat maxY = MAX(-top, scroll.contentSize.height - scroll.bounds.size.height);
    CGFloat y = MIN((CGFloat)target / 1000.0 - top, maxY);
    [scroll setContentOffset:CGPointMake(scroll.contentOffset.x, y) animated:animated != 0];
  }
}

/* SCROLL_COVER: node, milli-points a header hides at the top. A view resting at
   its start stays there. */
static void pudu_do_scroll_cover(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), milli = pudu_word(reader);
  if (!pudu_node_scrolls(node)) pudu_stream_defect("covered a node that does not scroll:", node);
  UIScrollView *scroll = (UIScrollView *)pudu_node_view(node);
  CGFloat top = (CGFloat)milli / 1000.0;
  UIEdgeInsets inset = scroll.contentInset;
  BOOL resting = scroll.contentOffset.y <= -inset.top;
  inset.top = top;
  scroll.contentInset = inset;
  UIEdgeInsets bars = scroll.verticalScrollIndicatorInsets;
  bars.top = top;
  scroll.verticalScrollIndicatorInsets = bars;
  if (resting) scroll.contentOffset = CGPointMake(scroll.contentOffset.x, -top);
}

static UIView *pudu_active_toast;

static void pudu_do_toast(pudu_reader *reader) {
  uint32_t tone = pudu_word(reader);
  uint32_t durationMs = pudu_word(reader);
  NSString *message = pudu_text(reader);
  if (tone > 3) pudu_stream_defect("used unknown toast tone", tone);
  uint32_t ms = durationMs == 0 ? 2500u : (durationMs < 200u ? 200u : (durationMs > 10000u ? 10000u : durationMs));
  [pudu_active_toast removeFromSuperview];
  UIVisualEffectView *pill = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterial]];
  pill.translatesAutoresizingMaskIntoConstraints = NO;
  pill.layer.cornerRadius = 18.0;
  pill.layer.cornerCurve = kCACornerCurveContinuous;
  pill.clipsToBounds = YES;
  pill.alpha = 0.0;
  UIColor *tint = tone == 1 ? UIColor.systemGreenColor
                : tone == 2 ? UIColor.systemOrangeColor
                : tone == 3 ? UIColor.systemRedColor
                            : UIColor.labelColor;
  UILabel *label = [UILabel new];
  label.translatesAutoresizingMaskIntoConstraints = NO;
  label.text = message;
  label.textColor = tint;
  label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
  label.numberOfLines = 2;
  label.textAlignment = NSTextAlignmentCenter;
  [pill.contentView addSubview:label];
  [NSLayoutConstraint activateConstraints:@[
    [label.topAnchor constraintEqualToAnchor:pill.contentView.topAnchor constant:10],
    [label.bottomAnchor constraintEqualToAnchor:pill.contentView.bottomAnchor constant:-10],
    [label.leadingAnchor constraintEqualToAnchor:pill.contentView.leadingAnchor constant:16],
    [label.trailingAnchor constraintEqualToAnchor:pill.contentView.trailingAnchor constant:-16],
  ]];
  [pudu_surface addSubview:pill];
  [NSLayoutConstraint activateConstraints:@[
    [pill.centerXAnchor constraintEqualToAnchor:pudu_surface.safeAreaLayoutGuide.centerXAnchor],
    [pill.bottomAnchor constraintEqualToAnchor:pudu_surface.safeAreaLayoutGuide.bottomAnchor constant:-16],
    [pill.widthAnchor constraintLessThanOrEqualToAnchor:pudu_surface.safeAreaLayoutGuide.widthAnchor constant:-32],
  ]];
  pudu_active_toast = pill;
  [UIView animateWithDuration:0.22 animations:^{ pill.alpha = 1.0; }];
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)ms * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
    if (pudu_active_toast == pill) pudu_active_toast = nil;
    [UIView animateWithDuration:0.22 animations:^{ pill.alpha = 0.0; } completion:^(BOOL done) { (void)done; [pill removeFromSuperview]; }];
  });
}

/* NAVIGATE: read and checked whole, then shown over the screen in place of a ROOT. */
static void pudu_do_navigate(pudu_reader *reader) {
  NSDictionary *desired = pudu_navigation_read(reader);
  pudu_tabs_close();
  [pudu_shown_root removeFromSuperview];
  pudu_shown_root = nil;
  pudu_navigation_show(pudu_surface.window.rootViewController, desired);
}

/* TABS: read and checked whole, then shown over the screen in place of a ROOT or NAVIGATE. */
static void pudu_do_tabs(pudu_reader *reader) {
  NSDictionary *desired = pudu_tabs_read(reader);
  [pudu_shown_root removeFromSuperview];
  pudu_shown_root = nil;
  pudu_tabs_show(pudu_surface.window.rootViewController, desired);
}

static void (*const pudu_instruction_table[PUDU_UI_INSTRUCTIONS])(pudu_reader *) = {
  [PUDU_UI_CREATE] = pudu_do_create, [PUDU_UI_TEXT] = pudu_do_text, [PUDU_UI_APPEND] = pudu_do_append,
  [PUDU_UI_ROOT] = pudu_do_root, [PUDU_UI_TAG] = pudu_do_tag, [PUDU_UI_RESET] = pudu_do_reset,
  [PUDU_UI_STATE] = pudu_do_state, [PUDU_UI_HINT] = pudu_do_hint, [PUDU_UI_NAME] = pudu_do_name,
  [PUDU_UI_INSERT] = pudu_place, [PUDU_UI_REMOVE] = pudu_do_remove, [PUDU_UI_MOVE] = pudu_place,
  [PUDU_UI_THEME] = pudu_do_theme, [PUDU_UI_APPEARANCE] = pudu_do_appearance, [PUDU_UI_STYLE] = pudu_do_style,
  [PUDU_UI_COLOR] = pudu_do_color, [PUDU_UI_RANGE] = pudu_do_range, [PUDU_UI_COLUMNS] = pudu_do_columns,
  [PUDU_UI_MATERIAL_SET] = pudu_do_material, [PUDU_UI_GESTURES] = pudu_do_gestures, [PUDU_UI_ALERT] = pudu_do_alert,
  [PUDU_UI_VALUE] = pudu_do_value, [PUDU_UI_HAPTIC] = pudu_do_haptic, [PUDU_UI_TRAITS] = pudu_do_traits,
  [PUDU_UI_ACCESS_HINT] = pudu_do_access_hint, [PUDU_UI_ACCESS_VALUE] = pudu_do_access_value,
  [PUDU_UI_MENU] = pudu_do_menu, [PUDU_UI_ANIMATE] = pudu_do_animate, [PUDU_UI_NAVIGATE] = pudu_do_navigate,
  [PUDU_UI_REFRESH] = pudu_do_refresh, [PUDU_UI_FETCH] = pudu_do_fetch, [PUDU_UI_CANCEL] = pudu_do_cancel,
  [PUDU_UI_WAKE] = pudu_do_wake, [PUDU_UI_BOUNDS] = pudu_do_bounds, [PUDU_UI_OPTIONS] = pudu_do_options,
  [PUDU_UI_COUNT] = pudu_do_count, [PUDU_UI_MOMENT] = pudu_do_moment, [PUDU_UI_SOURCE] = pudu_do_source,
  [PUDU_UI_OPEN] = pudu_do_open, [PUDU_UI_FOLLOW] = pudu_do_follow, [PUDU_UI_KEEP] = pudu_do_keep, [PUDU_UI_IMMERSIVE] = pudu_do_immersive, [PUDU_UI_SHARE] = pudu_do_share, [PUDU_UI_COPY] = pudu_do_copy, [PUDU_UI_PASTE] = pudu_do_paste,
  [PUDU_UI_STATUS] = pudu_do_status, [PUDU_UI_FRAME] = pudu_do_frame,
  [PUDU_UI_KEYCHAIN] = pudu_do_keychain, [PUDU_UI_POWER_QUERY] = pudu_do_power_query, [PUDU_UI_MEDIA_PICK] = pudu_do_media_pick, [PUDU_UI_ACTIONS] = pudu_do_actions,
  [PUDU_UI_TRANSFORM] = pudu_do_transform, [PUDU_UI_OPACITY] = pudu_do_opacity,
  [PUDU_UI_BOX] = pudu_do_box,
  [PUDU_UI_LAYOUT] = pudu_do_layout,
  [PUDU_UI_DRAW] = pudu_do_draw,
  [PUDU_UI_FOCUS] = pudu_do_focus, [PUDU_UI_SCROLL_TO] = pudu_do_scroll_to,
  [PUDU_UI_TOAST] = pudu_do_toast,
  [PUDU_UI_DIRS] = pudu_do_dirs, [PUDU_UI_LOCALE] = pudu_do_locale,
  [PUDU_UI_FONT] = pudu_do_font, [PUDU_UI_PREF] = pudu_do_pref, [PUDU_UI_INPUT_MODE] = pudu_do_input_mode,
  [PUDU_UI_ANNOUNCE] = pudu_do_announce, [PUDU_UI_A11Y_QUERY] = pudu_do_a11y_query,
  [PUDU_UI_NET_QUERY] = pudu_do_net_query, [PUDU_UI_WS_OPEN] = pudu_do_ws_open,
  [PUDU_UI_WS_SEND] = pudu_do_ws_send, [PUDU_UI_WS_CLOSE] = pudu_do_ws_close, [PUDU_UI_BIOMETRIC] = pudu_do_biometric,
  [PUDU_UI_NOTIFY] = pudu_do_notify, [PUDU_UI_SCREEN_CFG] = pudu_do_screen_cfg, [PUDU_UI_BLUR] = pudu_do_blur,
  [PUDU_UI_PERM_QUERY] = pudu_do_perm_query,
  [PUDU_UI_HIT_SLOP] = pudu_do_hit_slop,
  [PUDU_UI_PREFETCH_IMAGE] = pudu_do_prefetch_image,
  [PUDU_UI_IMAGE_TINT] = pudu_do_image_tint,
  [PUDU_UI_VIBRATE] = pudu_do_vibrate,
  [PUDU_UI_PRINT_HTML] = pudu_do_print_html,
  [PUDU_UI_SENSOR_WATCH] = pudu_do_sensor_watch,
  [PUDU_UI_SCAN_CODE] = pudu_do_scan_code,
  [PUDU_UI_REGISTER_PUSH] = pudu_do_register_push,
  [PUDU_UI_GRADIENT] = pudu_do_gradient,
  [PUDU_UI_SCROLL_CONFIG] = pudu_do_scroll_config,
  [PUDU_UI_MAP_REGION] = pudu_do_map_region,
  [PUDU_UI_MEDIA_SEEK] = pudu_do_media_seek,
  [PUDU_UI_MEDIA_VOLUME] = pudu_do_media_volume,
  [PUDU_UI_APP_INFO] = pudu_do_app_info,
  [PUDU_UI_SCREEN_CAPTURE] = pudu_do_screen_capture,
  [PUDU_UI_CELLULAR] = pudu_do_cellular,
  [PUDU_UI_SYSTEM_UI] = pudu_do_system_ui,
  [PUDU_UI_SPLASH_HIDE] = pudu_do_splash_hide,
  [PUDU_UI_APPLE_AUTH] = pudu_do_apple_auth,
  [PUDU_UI_SAVE_TO_LIBRARY] = pudu_do_save_to_library,
  [PUDU_UI_IMAGE_EDIT] = pudu_do_image_edit,
  [PUDU_UI_VIDEO_THUMB] = pudu_do_video_thumb,
  [PUDU_UI_WATCH_HEADING] = pudu_do_watch_heading,
  [PUDU_UI_GEOCODE] = pudu_do_geocode,
  [PUDU_UI_REVERSE_GEOCODE] = pudu_do_reverse_geocode,
  [PUDU_UI_BG_TASK] = pudu_do_bg_task,
  [PUDU_UI_LAUNCH_INTENT] = pudu_do_launch_intent,
  [PUDU_UI_CLIP_QUERY] = pudu_do_clip_query,
  [PUDU_UI_CLIP_SET_IMAGE] = pudu_do_clip_set_image,
  [PUDU_UI_TORCH] = pudu_do_torch,
  [PUDU_UI_QUICK_ACTIONS] = pudu_do_quick_actions,
  [PUDU_UI_SPEECH_LISTEN] = pudu_do_speech_listen,
  [PUDU_UI_GEOFENCE] = pudu_do_geofence,
  [PUDU_UI_BLE_SCAN] = pudu_do_ble_scan,
  [PUDU_UI_NFC_SCAN] = pudu_do_nfc_scan,
  [PUDU_UI_IAP_QUERY] = pudu_do_iap_query,
  [PUDU_UI_IAP_PURCHASE] = pudu_do_iap_purchase,
  [PUDU_UI_IAP_RESTORE] = pudu_do_iap_restore,
  [PUDU_UI_AUDIO_SESSION] = pudu_do_audio_session,
  [PUDU_UI_AUDIO_RECORD] = pudu_do_audio_record,
  [PUDU_UI_DIAG_QUERY] = pudu_do_diag_query,
  [PUDU_UI_LIVE_PROGRESS] = pudu_do_live_progress,
  [PUDU_UI_KEEP_AWAKE] = pudu_do_keep_awake,
  [PUDU_UI_CONTACTS_QUERY] = pudu_do_contacts_query,
  [PUDU_UI_CONTACTS_ADD] = pudu_do_contacts_add,
  [PUDU_UI_CONTACTS_DELETE] = pudu_do_contacts_delete,
  [PUDU_UI_CALENDAR_QUERY] = pudu_do_calendar_query,
  [PUDU_UI_CALENDAR_DELETE] = pudu_do_calendar_delete,
  [PUDU_UI_HAPTIC_PLAY] = pudu_do_haptic_play,
  [PUDU_UI_LOCALE_QUERY] = pudu_do_locale_query,
  [PUDU_UI_FONT_LOAD] = pudu_do_font_load,
  [PUDU_UI_NET_DETAILS] = pudu_do_net_details,
  [PUDU_UI_DOWNLOAD_FILE] = pudu_do_download_file,
  [PUDU_UI_UPLOAD_FILE] = pudu_do_upload_file,
  [PUDU_UI_REMINDERS_QUERY] = pudu_do_reminders_query,
  [PUDU_UI_REMINDERS_ADD] = pudu_do_reminders_add,
  [PUDU_UI_REMINDERS_COMPLETE] = pudu_do_reminders_complete,
  [PUDU_UI_PLUGIN_CALL] = pudu_do_plugin_call,
  [PUDU_UI_CUSTOM_PROP] = pudu_do_custom_prop,
  [PUDU_UI_TEXT_FLOW] = pudu_do_text_flow, [PUDU_UI_SCROLL_COVER] = pudu_do_scroll_cover,
  [PUDU_UI_PERMISSIONS] = pudu_do_permissions, [PUDU_UI_PERMISSION] = pudu_do_permission,
  [PUDU_UI_SETTINGS] = pudu_do_settings, [PUDU_UI_TABS] = pudu_do_tabs,
  [PUDU_UI_STORE_READ] = pudu_do_store_read, [PUDU_UI_STORE_WRITE] = pudu_do_store_write, [PUDU_UI_STORE_REMOVE] = pudu_do_store_remove,
  [PUDU_UI_DEVICE] = pudu_do_device, [PUDU_UI_NETWORK] = pudu_do_network, [PUDU_UI_AWAKE] = pudu_do_awake,
  [PUDU_UI_LOCATE] = pudu_do_locate, [PUDU_UI_TRACK] = pudu_do_track,
  [PUDU_UI_SCHEDULE_NOTE] = pudu_do_schedule_note, [PUDU_UI_UNNOTIFY] = pudu_do_unnotify, [PUDU_UI_AUTHENTICATE] = pudu_do_authenticate,
  [PUDU_UI_BROWSE] = pudu_do_browse, [PUDU_UI_SPEAK] = pudu_do_speak, [PUDU_UI_HUSH] = pudu_do_hush,
  [PUDU_UI_BATTERY] = pudu_do_battery, [PUDU_UI_BRIGHTNESS] = pudu_do_brightness, [PUDU_UI_ORIENTATION] = pudu_do_orientation,
  [PUDU_UI_SENSE] = pudu_do_sense, [PUDU_UI_PICK_IMAGE] = pudu_do_pick_image,
  [PUDU_UI_LOAD] = pudu_do_load, [PUDU_UI_MEDIA] = pudu_do_media, [PUDU_UI_AUDIO] = pudu_do_audio,
  [PUDU_UI_DISMISS_KEYBOARD] = pudu_do_dismiss_keyboard, [PUDU_UI_BACK] = pudu_do_back,
  [PUDU_UI_PICK_CONTACT] = pudu_do_pick_contact, [PUDU_UI_PICK_DOCUMENT] = pudu_do_pick_document,
  [PUDU_UI_TAKE_PHOTO] = pudu_do_take_photo, [PUDU_UI_RECORD] = pudu_do_record, [PUDU_UI_BADGE] = pudu_do_badge,
  [PUDU_UI_SECURE] = pudu_do_secure, [PUDU_UI_BRIEF_TOAST] = pudu_do_brief_toast,
  [PUDU_UI_SHARE_FILE] = pudu_do_share_file, [PUDU_UI_REVIEW] = pudu_do_review, [PUDU_UI_ADD_EVENT] = pudu_do_add_event,
  [PUDU_UI_COMPOSE_MAIL] = pudu_do_compose_mail, [PUDU_UI_COMPOSE_MESSAGE] = pudu_do_compose_message,
};

/* Applies one commit: every instruction in order inside one CATransaction. */
void pudu_ui_apply(const void *stream, uint64_t length) {
  double apply_start_ms = CACurrentMediaTime() * 1000.0;
  pudu_reader reader = { stream, length, 0 };
  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  while (reader.at < reader.length) {
    uint32_t code = pudu_word(&reader);
    if (code >= PUDU_UI_INSTRUCTIONS || pudu_instruction_table[code] == NULL) pudu_stream_defect("used unknown instruction", code);
    pudu_instruction_table[code](&reader);
  }
  pudu_list_reload();
  [CATransaction commit];
  pudu_motion_commit(pudu_surface);
  double decode_end_ms = CACurrentMediaTime() * 1000.0;
  if (pudu_first_frame_ms < 0) {
    [pudu_surface layoutIfNeeded];
    double now_ms = CACurrentMediaTime() * 1000.0;
    pudu_first_frame_ms = now_ms - pudu_main_started_ms;
    printf("PUDU_FIRST_FRAME_MS %.1f\n", pudu_first_frame_ms);
    printf("PUDU_PERF uikit_boot_ms=%.2f pudu_code_ms=%.3f first_decode_ms=%.3f first_layout_ms=%.3f nodes=%u\n",
           pudu_did_finish_ms - pudu_main_started_ms, apply_start_ms - pudu_program_started_ms,
           decode_end_ms - apply_start_ms, now_ms - decode_end_ms, pudu_arena_live);
    fflush(stdout);
  } else {
    double dt = decode_end_ms - apply_start_ms;
    pudu_steady_commits++;
    pudu_steady_sum_ms += dt;
    if (dt > pudu_steady_max_ms) pudu_steady_max_ms = dt;
  }
}

/* Prints what each shown node reports, in the order the screen shows them. */
static void pudu_report(UIView *view) {
  if (view == nil) return;
  CFTypeRef target = (__bridge CFTypeRef)view;
  uint32_t node = UINT32_MAX;
  for (uint32_t i = 0; i < pudu_arena_high; i++) {
    if (pudu_arena[i].view == target) { node = i; break; }
  }
  if (node == UINT32_MAX) return;
  const pudu_kind *kind = pudu_node_kind(node);
  if (kind->shown != NULL) printf("PUDU_LABEL %s\n", kind->shown(view).UTF8String);
  if (kind->children != NULL) {
    for (UIView *child in kind->children(view).arrangedSubviews) pudu_report(child);
  }
}

/* The self-tests an environment variable selects, the first set one winning;
   each calls `done` once the program may stop. */
typedef struct {
  const char *variable;
  void (*run)(void (^done)(void));
} pudu_self_test;
static void pudu_run_capabilities(void (^done)(void)) { pudu_test_capabilities(pudu_nodes_snapshot(), done); }
static void pudu_run_images(void (^done)(void)) { pudu_test_images(pudu_nodes_snapshot(), done); }
static void pudu_run_controls(void (^done)(void)) { pudu_test_controls(pudu_nodes_snapshot(), pudu_kinds_snapshot(), done); }
static void pudu_run_fetch(void (^done)(void)) { pudu_test_fetch(pudu_surface, done); }
static void pudu_run_refresh(void (^done)(void)) { pudu_test_refresh(pudu_surface, done); }
static void pudu_run_material(void (^done)(void)) { pudu_test_material(pudu_nodes_snapshot(), done); }
static void pudu_run_list(void (^done)(void)) { pudu_test_list(pudu_nodes_snapshot(), done); }
static void pudu_run_theme(void (^done)(void)) { pudu_test_theme(pudu_surface, pudu_nodes_snapshot(), done); }
static void pudu_run_keyboard(void (^done)(void)) { pudu_test_keyboard(pudu_surface, pudu_shown_root, pudu_nodes_snapshot(), done); }
static const pudu_self_test pudu_self_tests[] = {
  { "PUDU_UI_CAPABILITY_TEST", pudu_run_capabilities }, { "PUDU_UI_LINK_TEST", pudu_test_link },
  { "PUDU_UI_TABS_TEST", pudu_test_tabs }, { "PUDU_UI_PERMISSION_TEST", pudu_test_permissions },
  { "PUDU_UI_SYSTEM_TEST", pudu_test_system }, { "PUDU_UI_IMAGE_TEST", pudu_run_images },
  { "PUDU_UI_CONTROLS_TEST", pudu_run_controls }, { "PUDU_UI_NAVIGATION_TEST", pudu_test_navigation },
  { "PUDU_UI_FETCH_TEST", pudu_run_fetch }, { "PUDU_UI_REFRESH_TEST", pudu_run_refresh },
  { "PUDU_UI_MATERIAL_TEST", pudu_run_material }, { "PUDU_UI_LIST_TEST", pudu_run_list },
  { "PUDU_UI_THEME_TEST", pudu_run_theme }, { "PUDU_UI_KEYBOARD_TEST", pudu_run_keyboard },
  { "PUDU_UI_LOCATION_TEST", pudu_test_location }, { "PUDU_UI_SERVICES_TEST", pudu_test_services },
  { "PUDU_UI_WEB_TEST", pudu_test_web }, { "PUDU_UI_DEVICE_TEST", pudu_test_device },
};

@interface PuduAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end
@implementation PuduAppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
  (void)application;
  (void)options;
  pudu_did_finish_ms = CACurrentMediaTime() * 1000.0;
  UIViewController *controller = [PuduRootController new];
  controller.view.backgroundColor = UIColor.systemBackgroundColor;
  pudu_surface = controller.view;
  pudu_arena_reset();
  pudu_theme_reset();
  pudu_invalidate_fonts();
  [NSNotificationCenter.defaultCenter addObserverForName:UIContentSizeCategoryDidChangeNotification
                                                  object:nil queue:nil
                                              usingBlock:^(NSNotification *note) { (void)note; pudu_invalidate_fonts(); }];
  pudu_alert_presenter = controller;
  pudu_observe_lifecycle();
  pudu_observe_memory();
  pudu_observe_keyboard();
  pudu_notify_launch();
  pudu_target = [PuduTarget new];
  /* Line-buffered output: a report reaches the console as soon as it is
     written, so a reader waiting on a line never waits on the buffer. */
  setvbuf(stdout, NULL, _IOLBF, 0);
  self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  self.window.rootViewController = controller;
  [self.window makeKeyAndVisible];
  pudu_available = pudu_available_area(pudu_surface);
  /* Immediate run-loop block (no afterDelay:0 timer stall, and not the main
     dispatch queue because Pudu's wait pumps CFRunLoop directly). */
  CFRunLoopPerformBlock(CFRunLoopGetMain(), kCFRunLoopCommonModes, ^{ [self run]; });
  CFRunLoopWakeUp(CFRunLoopGetMain());
  if (getenv("PUDU_UI_SELFTEST") != NULL) [self performSelector:@selector(selfTest) withObject:nil afterDelay:0.5];
  /* The link that launched the application, if one did, is its first report. */
  NSURL *launched = options[UIApplicationLaunchOptionsURLKey];
  if (launched != nil) pudu_queue(PUDU_UI_LINKED, 0, launched.absoluteString, 0);
  if (pudu_restored != nil) pudu_queue(PUDU_UI_RESTORED, 0, pudu_restored, 0);
  pudu_restored = nil;
  return YES;
}
/* The system saves restorable state when the application leaves the
   foreground and offers it back only after it ended the application itself;
   a person quitting discards it. */
- (BOOL)application:(UIApplication *)application shouldSaveSecureApplicationState:(NSCoder *)coder {
  (void)application;
  (void)coder;
  return YES;
}
- (BOOL)application:(UIApplication *)application shouldRestoreSecureApplicationState:(NSCoder *)coder {
  (void)application;
  (void)coder;
  return YES;
}
- (void)application:(UIApplication *)application willEncodeRestorableStateWithCoder:(NSCoder *)coder {
  (void)application;
  if (pudu_kept != nil) [coder encodeObject:pudu_kept forKey:@"pudu.kept"];
}
/* Decoded before launch finishes; reported once the event queue is ready. */
- (void)application:(UIApplication *)application didDecodeRestorableStateWithCoder:(NSCoder *)coder {
  (void)application;
  pudu_restored = [coder decodeObjectOfClass:NSString.class forKey:@"pudu.kept"];
}
/* A link in one of the application's schemes, opened while it runs. */
- (BOOL)application:(UIApplication *)application openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options {
  (void)application;
  (void)options;
  if (url == nil) return NO;
  pudu_plugin_dispatch_open_url(url.absoluteString);
  pudu_queue(PUDU_UI_LINKED, 0, url.absoluteString, 0);
  return YES;
}
/* A universal link: a web page under one of the associated domains, handed
   over as a browsing activity rather than through openURL. */
- (BOOL)application:(UIApplication *)application continueUserActivity:(NSUserActivity *)activity
    restorationHandler:(void (^)(NSArray<id<UIUserActivityRestoring>> *))restorationHandler {
  (void)application;
  (void)restorationHandler;
  if (![activity.activityType isEqualToString:NSUserActivityTypeBrowsingWeb] || activity.webpageURL == nil) return NO;
  pudu_plugin_dispatch_open_url(activity.webpageURL.absoluteString);
  pudu_queue(PUDU_UI_LINKED, 0, activity.webpageURL.absoluteString, 0);
  return YES;
}
- (void)application:(UIApplication *)application didRegisterForRemoteNotificationsWithDeviceToken:(NSData *)deviceToken {
  (void)application;
  pudu_plugin_dispatch_push_token(deviceToken);
  pudu_push_did_register(deviceToken);
}
- (void)application:(UIApplication *)application didFailToRegisterForRemoteNotificationsWithError:(NSError *)error {
  (void)application;
  (void)error;
  pudu_push_did_fail();
}
- (void)application:(UIApplication *)application performActionForShortcutItem:(UIApplicationShortcutItem *)shortcutItem
  completionHandler:(void (^)(BOOL))completionHandler {
  (void)application;
  pudu_queue(PUDU_UI_QUICK_ACTION, 0, shortcutItem.type ?: @"", 0);
  completionHandler(YES);
}
- (void)run {
  pudu_program_started_ms = CACurrentMediaTime() * 1000.0;
  int status = pudu_program_run(0, NULL);
  if (pudu_steady_commits > 0) {
    printf("PUDU_STEADY_PERF commits=%u avg_ms=%.3f max_ms=%.3f\n",
           pudu_steady_commits, pudu_steady_sum_ms / (double)pudu_steady_commits, pudu_steady_max_ms);
  }
  printf("PUDU_PROGRAM_STATUS %d\n", status);
  fflush(stdout);
  if (getenv("PUDU_UI_SELFTEST") != NULL) {
    pudu_report(pudu_tabs != nil ? pudu_tabs_top() : pudu_navigator != nil ? pudu_navigation_top() : pudu_shown_root);
    if (getenv("PUDU_UI_CAPABILITY_TEST") != NULL) pudu_report_capabilities(pudu_nodes_snapshot());
    fflush(stdout);
    exit(status);
  }
}
/* Types PUDU_UI_TYPE into every field and switches every toggle on when it
   is set, taps every button as many times as PUDU_UI_SELFTEST says, then asks
   the program to stop, exactly as a user's input would arrive. */
- (void)selfTest {
  for (size_t index = 0; index < sizeof pudu_self_tests / sizeof pudu_self_tests[0]; index++) {
    if (getenv(pudu_self_tests[index].variable) == NULL) continue;
    pudu_self_tests[index].run(^{ pudu_queue(PUDU_UI_STOPPED, 0, nil, 0); });
    return;
  }
  int taps = atoi(getenv("PUDU_UI_SELFTEST"));
  const char *typed = getenv("PUDU_UI_TYPE");
  NSArray *nodes = pudu_nodes_snapshot();
  NSArray<NSNumber *> *kinds = pudu_kinds_snapshot();
  for (NSUInteger node = 0; typed != NULL && node < nodes.count; node++) {
    const pudu_kind *kind = &pudu_kind_table[kinds[node].unsignedIntValue];
    if (kind->fill != NULL) kind->fill(nodes[node], @(typed));
  }
  for (int i = 0; i < taps; i++) {
    for (NSUInteger node = 0; node < nodes.count; node++) {
      const pudu_kind *kind = &pudu_kind_table[kinds[node].unsignedIntValue];
      if (kind->press != NULL) kind->press(nodes[node]);
    }
  }
  pudu_queue(PUDU_UI_STOPPED, 0, nil, 0);
}
@end

int main(int argc, char **argv) {
  pudu_main_started_ms = (CACurrentMediaTime() * 1000.0);
  @autoreleasepool {
    return UIApplicationMain(argc, argv, nil, NSStringFromClass([PuduAppDelegate class]));
  }
}
