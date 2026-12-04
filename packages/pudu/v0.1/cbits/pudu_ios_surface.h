#ifndef PUDU_IOS_SURFACE_H
#define PUDU_IOS_SURFACE_H

/* Native GPU gradients, scroll container configuration, and MapKit viewports. */
#import <MapKit/MapKit.h>
#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>
#include <stdint.h>
#include "pudu_ios_nodes.h"
#include "pudu_ios_stream.h"

static UIColor *pudu_rgba_color(uint32_t rgba) {
  CGFloat r = (CGFloat)((rgba >> 24) & 0xFF) / 255.0;
  CGFloat g = (CGFloat)((rgba >> 16) & 0xFF) / 255.0;
  CGFloat b = (CGFloat)((rgba >> 8) & 0xFF) / 255.0;
  CGFloat a = (CGFloat)(rgba & 0xFF) / 255.0;
  return [UIColor colorWithRed:r green:g blue:b alpha:a];
}

/* GRADIENT: node, startX, startY, endX, endY (0..1000), startRgba, endRgba. */
static void pudu_do_gradient(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t sx = pudu_word(reader), sy = pudu_word(reader);
  uint32_t ex = pudu_word(reader), ey = pudu_word(reader);
  uint32_t start_rgba = pudu_word(reader), end_rgba = pudu_word(reader);
  UIView *view = pudu_node_view(node);
  CAGradientLayer *grad = nil;
  for (CALayer *sub in view.layer.sublayers) {
    if ([sub isKindOfClass:CAGradientLayer.class] && [sub.name isEqualToString:@"pudu.gradient"]) {
      grad = (CAGradientLayer *)sub;
      break;
    }
  }
  if (grad == nil) {
    grad = [CAGradientLayer layer];
    grad.name = @"pudu.gradient";
    [view.layer insertSublayer:grad atIndex:0];
  }
  grad.frame = view.bounds;
  grad.cornerRadius = view.layer.cornerRadius;
  grad.startPoint = CGPointMake((CGFloat)sx / 1000.0, (CGFloat)sy / 1000.0);
  grad.endPoint = CGPointMake((CGFloat)ex / 1000.0, (CGFloat)ey / 1000.0);
  grad.colors = @[ (id)pudu_rgba_color(start_rgba).CGColor, (id)pudu_rgba_color(end_rgba).CGColor ];
}

/* SCROLL_CONFIG: node, flags (bit 0 paging, bit 1 hideIndicators, bit 2 noBounce, bit 3 nestedScroll). */
static void pudu_do_scroll_config(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), flags = pudu_word(reader);
  UIView *view = pudu_node_view(node);
  if (![view isKindOfClass:UIScrollView.class]) return;
  UIScrollView *scroll = (UIScrollView *)view;
  scroll.pagingEnabled = (flags & 1u) != 0;
  BOOL show = (flags & 2u) == 0;
  scroll.showsVerticalScrollIndicator = show;
  scroll.showsHorizontalScrollIndicator = show;
  scroll.bounces = (flags & 4u) == 0;
  if ((flags & 8u) != 0) {
    scroll.delaysContentTouches = NO;
    scroll.canCancelContentTouches = YES;
  }
}

/* MAP_REGION: node, latMicro, lonMicro, latDeltaMicro, lonDeltaMicro, flags (bit 0 showsUser). */
static void pudu_do_map_region(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  int32_t lat_u = (int32_t)pudu_word(reader), lon_u = (int32_t)pudu_word(reader);
  int32_t dlat_u = (int32_t)pudu_word(reader), dlon_u = (int32_t)pudu_word(reader);
  uint32_t flags = pudu_word(reader);
  UIView *host = pudu_node_view(node);
  MKMapView *map = nil;
  for (UIView *sub in host.subviews) {
    if ([sub isKindOfClass:MKMapView.class]) {
      map = (MKMapView *)sub;
      break;
    }
  }
  if (map == nil) {
    map = [[MKMapView alloc] initWithFrame:host.bounds];
    map.translatesAutoresizingMaskIntoConstraints = NO;
    [host addSubview:map];
    [NSLayoutConstraint activateConstraints:@[
      [map.topAnchor constraintEqualToAnchor:host.topAnchor],
      [map.bottomAnchor constraintEqualToAnchor:host.bottomAnchor],
      [map.leadingAnchor constraintEqualToAnchor:host.leadingAnchor],
      [map.trailingAnchor constraintEqualToAnchor:host.trailingAnchor],
    ]];
  }
  map.showsUserLocation = (flags & 1u) != 0;
  CLLocationCoordinate2D center = CLLocationCoordinate2DMake((double)lat_u / 1e6, (double)lon_u / 1e6);
  MKCoordinateSpan span = MKCoordinateSpanMake(fmax((double)dlat_u / 1e6, 0.0005), fmax((double)dlon_u / 1e6, 0.0005));
  [map setRegion:MKCoordinateRegionMake(center, span) animated:YES];
}

#endif
