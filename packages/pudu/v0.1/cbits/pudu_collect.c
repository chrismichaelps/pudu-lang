/* Collecting memory on several cores, chosen while a program runs. */
#include "Rts.h"

/* The flags are read when a collection starts, so this holds from the next
   one. Parallel collection asked for on the command line is left as asked. */
void pudu_collect_together(uint32_t collectors) {
  if (RtsFlags.ParFlags.parGcEnabled) return;
  RtsFlags.ParFlags.parGcThreads = collectors;
  RtsFlags.ParFlags.parGcGen = 0;
  RtsFlags.ParFlags.parGcEnabled = true;
}
