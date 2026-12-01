#include "test/shared_library/a/probe.h"

#include "CompA.h"
#include "coco/stream_logger.h"

void run_a() {
  CompA comp;
  comp.coco_start();
  comp.begin();
  comp.stop();
}

const void* runtime_seen_from_a() { return coco::StreamMachineLogger::cout(); }
