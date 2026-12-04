#include <cstdint>
#include <cstring>
#include <new>

namespace {
struct Box {
  std::int32_t value;
};

std::int32_t released_boxes = 0;
std::int32_t active_boxes = 0;
Box shared_box{11};
}

extern "C" void *pudu_ffi_cpp_box_new(std::int32_t value) {
  Box *box = new (std::nothrow) Box{value};
  if (box != nullptr) {
    ++active_boxes;
  }
  return box;
}

extern "C" std::int32_t pudu_ffi_cpp_box_read(void *address) {
  return static_cast<Box *>(address)->value;
}

extern "C" void pudu_ffi_cpp_box_delete(void *address) {
  delete static_cast<Box *>(address);
  ++released_boxes;
  --active_boxes;
}

extern "C" void *pudu_ffi_cpp_box_null() { return nullptr; }

/* A reference-counted resource, which is what cairo, GObject, CoreFoundation
 * and COM all hand back: taking a reference returns the pointer it was given,
 * and every reference taken owes one drop. The count is what says whether a
 * boundary treated two references as two claims or mistook them for one. */
namespace {
int counted_references = 0;
Box counted_box{53};
}

extern "C" void *pudu_ffi_cpp_reference() {
  ++counted_references;
  return &counted_box;
}

extern "C" void pudu_ffi_cpp_drop_reference(void *) { --counted_references; }

extern "C" std::int32_t pudu_ffi_cpp_reference_count() { return counted_references; }

extern "C" void *pudu_ffi_cpp_box_shared() { return &shared_box; }

extern "C" void pudu_ffi_cpp_box_shared_release(void *) {}

extern "C" std::int32_t pudu_ffi_cpp_delete_count() {
  return released_boxes;
}

extern "C" std::int32_t pudu_ffi_cpp_active_count() { return active_boxes; }

/* A small struct passed and returned by value, which is what nearly every C
 * library worth calling does with its colours, points, and rectangles. Four
 * bytes, so a register carries it; the mixed one below is deliberately a size
 * and alignment the classifier has to think about. */
struct Tint {
  std::uint8_t red;
  std::uint8_t green;
  std::uint8_t blue;
  std::uint8_t alpha;
};

struct Span {
  double start;
  std::int32_t count;
};

extern "C" std::int32_t pudu_ffi_cpp_tint_sum(Tint tint) {
  return tint.red + tint.green + tint.blue + tint.alpha;
}

extern "C" Tint pudu_ffi_cpp_tint_make(std::int32_t base) {
  return Tint{static_cast<std::uint8_t>(base), static_cast<std::uint8_t>(base + 1),
              static_cast<std::uint8_t>(base + 2), static_cast<std::uint8_t>(base + 3)};
}

extern "C" double pudu_ffi_cpp_span_end(Span span) { return span.start + span.count; }

extern "C" Span pudu_ffi_cpp_span_make(double start, std::int32_t count) {
  return Span{start, count};
}

extern "C" const char *pudu_ffi_cpp_text_static(std::int32_t which) {
  return which == 0 ? "borrowed from the library" : "";
}

extern "C" const char *pudu_ffi_cpp_text_none() { return nullptr; }

extern "C" std::int8_t pudu_ffi_cpp_i8(std::int8_t value) { return value; }
extern "C" std::int16_t pudu_ffi_cpp_i16(std::int16_t value) { return value; }
extern "C" std::int32_t pudu_ffi_cpp_i32(std::int32_t value) { return value; }
extern "C" std::int64_t pudu_ffi_cpp_i64(std::int64_t value) { return value; }
extern "C" std::uint8_t pudu_ffi_cpp_u8(std::uint8_t value) { return value; }
extern "C" std::uint16_t pudu_ffi_cpp_u16(std::uint16_t value) { return value; }
extern "C" std::uint32_t pudu_ffi_cpp_u32(std::uint32_t value) { return value; }
extern "C" std::uint64_t pudu_ffi_cpp_u64(std::uint64_t value) { return value; }
extern "C" float pudu_ffi_cpp_f32(float value) { return value; }
extern "C" double pudu_ffi_cpp_f64(double value) { return value; }
extern "C" bool pudu_ffi_cpp_bool(bool value) { return !value; }
extern "C" void pudu_ffi_cpp_void() {}

struct Labelled {
  const char *label;
  std::uint64_t count;
};

extern "C" Labelled pudu_ffi_cpp_labelled(const char *label, std::uint64_t count) {
  return Labelled{label, count};
}

extern "C" Labelled pudu_ffi_cpp_labelled_none() { return Labelled{nullptr, 1}; }

extern "C" std::uint64_t pudu_ffi_cpp_labelled_measure(Labelled value) {
  return std::strcmp(value.label, u8"héllø 🐧") == 0 ? value.count : 0;
}

extern "C" const char *pudu_ffi_cpp_invalid_utf8() {
  static const char invalid[] = {static_cast<char>(0xc3), '(', '\0'};
  return invalid;
}

/* A resource made and handed back beside text the caller cannot read. The
 * library did its work: the box exists and its release is owed whatever the
 * text turns out to be. Nothing about a decoding failure frees it, so this is
 * the shape that says whether the boundary discharges an obligation it can no
 * longer report a value for. */
extern "C" const char *pudu_ffi_cpp_invalid_utf8_with_box(void **produced) {
  *produced = pudu_ffi_cpp_box_new(29);
  return pudu_ffi_cpp_invalid_utf8();
}

/* Nested records, which is what a camera, a font, and a sound all are. The
 * question these answer is whether a struct of structs may be described to the
 * bridge as the leaves it flattens to, or whether the nesting itself has to
 * cross. */
struct Pair {
  float x;
  float y;
};

struct Frame {
  Pair offset;
  Pair target;
  float rotation;
  float zoom;
};

struct Mixed {
  std::uint8_t tag;
  Pair point;
  double weight;
};

extern "C" float pudu_ffi_cpp_frame_sum(Frame frame) {
  return frame.offset.x + frame.offset.y + frame.target.x + frame.target.y + frame.rotation +
         frame.zoom;
}

extern "C" Frame pudu_ffi_cpp_frame_make(float base) {
  return Frame{{base, base + 1}, {base + 2, base + 3}, base + 4, base + 5};
}

extern "C" double pudu_ffi_cpp_mixed_sum(Mixed mixed) {
  return mixed.tag + mixed.point.x + mixed.point.y + mixed.weight;
}

/* Writing through a pointer the caller supplied, which is how most C libraries
 * hand back the resource they just made. The status is the result and the thing
 * itself arrives in the slot, so both have to survive the crossing.
 *
 * The three names a library gives this shape: it worked and here it is, it
 * failed but you still own what it made, and it failed with nothing to own. The
 * middle one is the case a program cannot be allowed to miss, because the
 * resource leaks when it does. */
extern "C" std::int32_t pudu_ffi_cpp_open_box(std::int32_t request, void **out) {
  if (request == 0) {
    *out = pudu_ffi_cpp_box_new(21);
    return 0;
  }
  if (request == 1) {
    *out = pudu_ffi_cpp_box_new(22);
    return 5;
  }
  return 9;
}

extern "C" void pudu_ffi_cpp_write_i32(std::int32_t *out) { *out = 42; }

/* Zero written on purpose. Nothing observable separates this from a library
 * that wrote nothing at all, which is why a scalar slot is an assertion the
 * declaration makes rather than a fact the boundary checks. */
extern "C" void pudu_ffi_cpp_write_zero(std::int32_t *out) { *out = 0; }

extern "C" void pudu_ffi_cpp_write_f64(double *out) { *out = 2.5; }

extern "C" void pudu_ffi_cpp_write_text(const char **out) { *out = u8"héllø 🐧"; }

extern "C" void pudu_ffi_cpp_write_nothing(const char **) {}

extern "C" void pudu_ffi_cpp_write_mixed(Mixed *out) {
  *out = Mixed{7, {1.5f, -2.25f}, 0.125};
}

extern "C" std::int32_t pudu_ffi_cpp_write_sum(std::int32_t left, std::int32_t right,
                                               std::int32_t *out) {
  *out = left + right;
  return left - right;
}

/* A run of bytes the library only reads. The sum is over every byte, so a
 * crossing that truncated or misaligned the run answers differently rather than
 * plausibly, and noughts inside it are counted like any other byte — which is
 * the difference between a run of bytes and a piece of text. */
extern "C" std::int32_t pudu_ffi_cpp_byte_sum(const unsigned char *data, std::int32_t length) {
  std::int32_t total = 0;
  for (std::int32_t index = 0; index < length; index++) {
    total += data[index];
  }
  return total;
}

/* Whether the address is one the library may read at all. A run of no bytes is
 * still a place, and a library given nought instead would fault on a length it
 * was told was zero. */
extern "C" bool pudu_ffi_cpp_byte_address(const unsigned char *data, std::int32_t) {
  return data != nullptr;
}

extern "C" std::int32_t pudu_ffi_cpp_anchor() { return 1; }

struct PaddedInner {
  double value;
  std::uint8_t inner;
};

struct PaddedOuter {
  PaddedInner nested;
  std::uint8_t outer;
};

extern "C" PaddedOuter pudu_ffi_cpp_padded(PaddedOuter value) {
  return PaddedOuter{{value.nested.value + 1, value.nested.inner},
                     static_cast<std::uint8_t>(value.outer + 1)};
}

extern "C" void pudu_ffi_cpp_padded_slot(PaddedOuter *out) {
  *out = PaddedOuter{{7.0, 9}, 11};
}

struct WidePadded {
  PaddedOuter members[12];
};

extern "C" WidePadded pudu_ffi_cpp_padded_wide() {
  WidePadded wide{};
  wide.members[11] = PaddedOuter{{13.0, 15}, 17};
  return wide;
}

/* Calls back once per index with the context it was handed, as a sort or a
 * traversal does, and sums what the callback answers. */
extern "C" std::int64_t pudu_ffi_each(std::int64_t count, std::int64_t (*visit)(void *, std::int64_t),
                                      void *context) {
  std::int64_t total = 0;
  for (std::int64_t index = 0; index < count; ++index) total += visit(context, index);
  return total;
}

/* Calls back once with the widest crossing the foreign bridge admits: the
 * context and thirty-one values, which is a callback's whole declared
 * width. */
extern "C" std::int64_t pudu_ffi_wide(
    std::int64_t (*visit)(void *, std::int64_t v0, std::int64_t v1, std::int64_t v2,
                          std::int64_t v3, std::int64_t v4, std::int64_t v5, std::int64_t v6,
                          std::int64_t v7, std::int64_t v8, std::int64_t v9, std::int64_t v10,
                          std::int64_t v11, std::int64_t v12, std::int64_t v13, std::int64_t v14,
                          std::int64_t v15, std::int64_t v16, std::int64_t v17, std::int64_t v18,
                          std::int64_t v19, std::int64_t v20, std::int64_t v21, std::int64_t v22,
                          std::int64_t v23, std::int64_t v24, std::int64_t v25, std::int64_t v26,
                          std::int64_t v27, std::int64_t v28, std::int64_t v29, std::int64_t v30),
    void *context) {
  return visit(context, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21,
               22, 23, 24, 25, 26, 27, 28, 29, 30, 31);
}

/* A box a function may be handed or not: reading one that is absent answers
 * the fallback, as a library taking an optional object does. */
namespace {
struct OptionalBox {
  std::int32_t value;
};
}

extern "C" void *pudu_ffi_optional_new(std::int32_t value) {
  return new (std::nothrow) OptionalBox{value};
}

extern "C" void pudu_ffi_optional_delete(void *box) { delete static_cast<OptionalBox *>(box); }

extern "C" std::int32_t pudu_ffi_optional_read(void *box, std::int32_t fallback) {
  return box == nullptr ? fallback : static_cast<OptionalBox *>(box)->value;
}

namespace {
using Visit = std::int64_t (*)(void *, std::int64_t);
using Finish = std::int64_t (*)(void *);
Visit retained_visit;
void *retained_context;
std::int32_t run_releases;
}

extern "C" void pudu_ffi_save_visit(Visit visit) { retained_visit = visit; }
extern "C" void pudu_ffi_save_context(void *context) { retained_context = context; }
extern "C" std::int64_t pudu_ffi_fire_visit(std::int64_t value) {
  return retained_visit == nullptr ? -1 : retained_visit(retained_context, value);
}

extern "C" std::int64_t pudu_ffi_visit_pair(Visit tick, Finish finish, void *context) {
  return tick(context, 4) + finish(context);
}

extern "C" std::int64_t pudu_ffi_visit_bytes(
    std::int64_t (*visit)(const unsigned char *, std::uint64_t, void *), void *context) {
  const unsigned char bytes[] = {3, 0, 9};
  return visit(bytes, sizeof bytes, context) + visit(nullptr, 0, context);
}

extern "C" bool pudu_ffi_mutate_run(std::int32_t *data, std::int64_t count) {
  for (std::int64_t i = 0; i < count; ++i) data[i] += 10;
  return data != nullptr;
}

extern "C" std::int32_t *pudu_ffi_return_run(std::uint64_t *length) {
  auto *data = new (std::nothrow) std::int32_t[2]{7, 11};
  *length = data == nullptr ? 0 : 2;
  return data;
}
extern "C" void pudu_ffi_release_run(void *data) {
  delete[] static_cast<std::int32_t *>(data);
  ++run_releases;
}
extern "C" std::int32_t pudu_ffi_run_releases() { return run_releases; }
