#ifndef PUDU_IOS_ESSENTIALS_H
#define PUDU_IOS_ESSENTIALS_H

/* Platform essentials for the iOS host:
   129 DIRS       -> sandboxed Documents / Caches / Temp paths (event 61)
   130 LOCALE     -> language, region, currency, timezone, 24h clock (event 62)
   131 FONT       -> custom runtime font registration & application (CoreText)
   132 PREF       -> fast NSUserDefaults get/set/remove (event 63)
   133 INPUT_MODE -> keyboardType, returnKeyType, secureTextEntry, autocap,
                     autocorrection, length limit
   134 ANNOUNCE   -> VoiceOver live announcement
   135 A11Y_QUERY -> reduceMotion, boldText, voiceOver, fontScale (event 64) */
#import <UIKit/UIKit.h>
#import <CoreText/CoreText.h>
#include <math.h>
#include <stdint.h>
#include "pudu_ios_events.h"
#include "pudu_ios_kinds.h"
#include "pudu_ios_nodes.h"
#include "pudu_ios_stream.h"

static void pudu_do_dirs(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject ?: @"";
  NSString *caches = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject ?: @"";
  NSString *tmp = NSTemporaryDirectory() ?: @"";
  NSString *payload = [NSString stringWithFormat:@"%@\t%@\t%@", docs, caches, tmp];
  pudu_queue(PUDU_UI_DIRS_EVENT, (NSInteger)tag, payload, 0);
}

static void pudu_do_locale(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSLocale *loc = NSLocale.currentLocale;
  NSString *lang = loc.localeIdentifier ?: @"en_US";
  NSString *region = [loc objectForKey:NSLocaleCountryCode] ?: @"";
  NSString *currency = [loc objectForKey:NSLocaleCurrencyCode] ?: @"";
  NSString *tz = NSTimeZone.localTimeZone.name ?: @"UTC";
  NSString *fmt = [NSDateFormatter dateFormatFromTemplate:@"j" options:0 locale:loc] ?: @"";
  BOOL is24 = [fmt rangeOfString:@"a"].location == NSNotFound;
  NSString *payload = [NSString stringWithFormat:@"%@\t%@\t%@\t%@\t%d", lang, region, currency, tz, is24 ? 1 : 0];
  pudu_queue(PUDU_UI_LOCALIZED, (NSInteger)tag, payload, 0);
}

static void pudu_do_font(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  CGFloat size = (CGFloat)pudu_word(reader) / 1000.0;
  NSString *pathOrName = pudu_text(reader);
  const pudu_kind *kind = pudu_node_kind(node);
  if (kind->style == NULL) pudu_stream_defect("applied a font to a node that shows no text:", node);
  CGFloat pts = size > 0.0 ? size : 17.0;
  UIFont *font = nil;
  if ([pathOrName hasPrefix:@"/"] || [pathOrName hasSuffix:@".ttf"] || [pathOrName hasSuffix:@".otf"]) {
    NSURL *url = [NSURL fileURLWithPath:pathOrName];
    CTFontManagerRegisterFontsForURL((__bridge CFURLRef)url, kCTFontManagerScopeProcess, NULL);
    NSArray *descs = CFBridgingRelease(CTFontManagerCreateFontDescriptorsFromURL((__bridge CFURLRef)url));
    if (descs.count > 0) {
      font = [UIFont fontWithDescriptor:(UIFontDescriptor *)descs.firstObject size:pts];
    }
  }
  if (font == nil && pathOrName.length > 0) font = [UIFont fontWithName:pathOrName size:pts];
  if (font == nil) font = [UIFont systemFontOfSize:pts];
  kind->style(pudu_node_view(node), font);
}

/* TEXT_FLOW: node, most lines (0 for none), ellipsis position, line-breaking
   strictness, break opportunities. The strategies have no strictness per
   language, so loose turns them off and the others keep the platform's own. */
enum { PUDU_CUTS = 4, PUDU_STRICTNESSES = 4, PUDU_STRICTNESS_LOOSE = 1, PUDU_BREAKS = 2, PUDU_BREAK_PHRASES = 1 };
static const NSLineBreakMode pudu_cut_modes[PUDU_CUTS] = {
  NSLineBreakByWordWrapping, NSLineBreakByTruncatingHead, NSLineBreakByTruncatingMiddle, NSLineBreakByTruncatingTail,
};

static void pudu_do_text_flow(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), lines = pudu_word(reader), cut = pudu_word(reader);
  uint32_t strictness = pudu_word(reader), breaks = pudu_word(reader);
  if (pudu_arena[node].kind != PUDU_UI_LABEL) pudu_stream_defect("set the text flow of a node that is not a label:", node);
  if (lines > INT32_MAX) pudu_stream_defect("set a line limit past the platform's range:", lines);
  if (cut >= PUDU_CUTS) pudu_stream_defect("used unknown ellipsis position", cut);
  if (strictness >= PUDU_STRICTNESSES) pudu_stream_defect("used unknown line-breaking strictness", strictness);
  if (breaks >= PUDU_BREAKS) pudu_stream_defect("used unknown break opportunity", breaks);
  UILabel *label = (UILabel *)pudu_node_view(node);
  label.numberOfLines = (NSInteger)lines;
  label.lineBreakMode = pudu_cut_modes[cut];
  label.lineBreakStrategy = (strictness == PUDU_STRICTNESS_LOOSE ? NSLineBreakStrategyNone : NSLineBreakStrategyStandard)
    | (breaks == PUDU_BREAK_PHRASES ? NSLineBreakStrategyHangulWordPriority : NSLineBreakStrategyNone);
}

static void pudu_do_pref(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t op = pudu_word(reader);
  NSString *key = pudu_text(reader);
  NSString *val = pudu_text(reader);
  if (op > 2) pudu_stream_defect("used unknown preference operation", op);
  NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
  if (op == 0) {
    NSString *found = [defaults stringForKey:key] ?: @"";
    pudu_queue(PUDU_UI_PREF_VALUE, (NSInteger)tag, found, found.length > 0 ? 1u : 0u);
  } else if (op == 1) {
    [defaults setObject:val forKey:key];
  } else {
    [defaults removeObjectForKey:key];
  }
}

static void pudu_do_input_mode(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t kb = pudu_word(reader);
  uint32_t ret = pudu_word(reader);
  uint32_t secure = pudu_word(reader);
  uint32_t autocap = pudu_word(reader);
  uint32_t correct = pudu_word(reader);
  uint32_t limit = pudu_word(reader);
  if (kb > 5) pudu_stream_defect("used unknown keyboard kind", kb);
  if (ret > 5) pudu_stream_defect("used unknown return key kind", ret);
  if (secure > 1) pudu_stream_defect("set secure input flag to", secure);
  if (autocap > 3) pudu_stream_defect("used unknown autocapitalization mode", autocap);
  if (correct > 1) pudu_stream_defect("set autocorrection flag to", correct);
  UITextAutocorrectionType correction = correct != 0 ? UITextAutocorrectionTypeYes : UITextAutocorrectionTypeNo;
  UITextSpellCheckingType spelling = correct != 0 ? UITextSpellCheckingTypeYes : UITextSpellCheckingTypeNo;
  static const UIKeyboardType kbMap[6] = {
    UIKeyboardTypeDefault, UIKeyboardTypeEmailAddress, UIKeyboardTypeNumberPad,
    UIKeyboardTypePhonePad, UIKeyboardTypeURL, UIKeyboardTypeDecimalPad,
  };
  static const UIReturnKeyType retMap[6] = {
    UIReturnKeyDefault, UIReturnKeyDone, UIReturnKeyNext,
    UIReturnKeySearch, UIReturnKeySend, UIReturnKeyGo,
  };
  static const UITextAutocapitalizationType capMap[4] = {
    UITextAutocapitalizationTypeNone, UITextAutocapitalizationTypeWords,
    UITextAutocapitalizationTypeSentences, UITextAutocapitalizationTypeAllCharacters,
  };
  UIView *view = pudu_node_view(node);
  if ([view isKindOfClass:UITextField.class]) {
    UITextField *field = (UITextField *)view;
    field.keyboardType = kbMap[kb];
    field.returnKeyType = retMap[ret];
    field.secureTextEntry = secure != 0;
    field.autocapitalizationType = capMap[autocap];
    field.autocorrectionType = correction;
    field.spellCheckingType = spelling;
    pudu_set_limit(field, limit);
  } else if ([view isKindOfClass:UITextView.class]) {
    UITextView *area = (UITextView *)view;
    area.keyboardType = kbMap[kb];
    area.returnKeyType = retMap[ret];
    area.secureTextEntry = secure != 0;
    area.autocapitalizationType = capMap[autocap];
    area.autocorrectionType = correction;
    area.spellCheckingType = spelling;
    pudu_set_limit(area, limit);
  } else {
    pudu_stream_defect("set input mode on a node that is not text input:", node);
  }
}

static void pudu_do_announce(pudu_reader *reader) {
  NSString *message = pudu_text(reader);
  if (message.length > 0) UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, message);
}

static void pudu_do_a11y_query(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t flags = 0;
  if (UIAccessibilityIsReduceMotionEnabled()) flags |= 1u;
  if (UIAccessibilityIsBoldTextEnabled()) flags |= 2u;
  if (UIAccessibilityIsVoiceOverRunning()) flags |= 4u;
  if (UIAccessibilityButtonShapesEnabled()) flags |= 8u;
  CGFloat bodyPt = [UIFont preferredFontForTextStyle:UIFontTextStyleBody].pointSize;
  int32_t scalePermille = (int32_t)lround((bodyPt / 17.0) * 1000.0);
  pudu_queue_words(PUDU_UI_A11Y_STATE, (NSInteger)tag, nil, flags, @[ @(scalePermille) ]);
}

#endif
