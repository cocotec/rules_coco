#include "test/shared_library/b/probe.h"

#include "CompB.h"
#include "coco/stream_logger.h"

void run_b() {
  CompB comp;
  comp.coco_start();
  comp.begin();
  comp.stop();
}

const void* runtime_seen_from_b() { return coco::StreamMachineLogger::cout(); }
