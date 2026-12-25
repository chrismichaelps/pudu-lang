/* How memory is collected, chosen while a program runs. */
#include "Rts.h"

/* The allocation area the executable is linked with. */
#define LINKED_AREA_BYTES (16u * 1024 * 1024)

/* The flags are read when a collection starts, so this holds from the next
   one. Parallel collection asked for on the command line is left as asked. */
void pudu_collect_together(uint32_t collectors) {
  if (RtsFlags.ParFlags.parGcEnabled) return;
  RtsFlags.ParFlags.parGcThreads = collectors;
  RtsFlags.ParFlags.parGcGen = 0;
  RtsFlags.ParFlags.parGcEnabled = true;
}

/* How long an idle program rests between two idle collections. A window
   program wakes for every event, and each wake would otherwise earn one. */
#define IDLE_COLLECTION_SECONDS 60

/* The areas are handed out in chunks, and a collection resizes every chunk
   when it ends, so a smaller area is the same number of smaller chunks. An
   area other than the linked one was asked for on the command line and is
   left alone. */
void pudu_allocate_sparingly(uint32_t megabytes) {
  uint32_t linked = LINKED_AREA_BYTES / BLOCK_SIZE;
  uint32_t area = megabytes * 1024 * 1024 / BLOCK_SIZE;
  if (RtsFlags.GcFlags.minAllocAreaSize != linked) return;
  RtsFlags.GcFlags.nurseryChunkSize = RtsFlags.GcFlags.nurseryChunkSize / (linked / area);
  RtsFlags.GcFlags.minAllocAreaSize = area;
  if (RtsFlags.GcFlags.interIdleGCWait == 0) {
    RtsFlags.GcFlags.interIdleGCWait = SecondsToTime(IDLE_COLLECTION_SECONDS);
  }
}
