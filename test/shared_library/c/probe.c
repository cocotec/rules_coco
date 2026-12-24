#include "test/shared_library/c/probe.h"

#include "coco_c/runtime.h"

int use_runtime(void) {
  CocoVectorSet set = coco_vector_set_create(sizeof(int));
  coco_vector_set_destroy(&set);
  return 0;
}
