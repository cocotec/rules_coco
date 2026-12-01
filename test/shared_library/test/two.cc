#include <cstdio>

#include "test/shared_library/a/probe.h"
#include "test/shared_library/b/probe.h"

int main() {
  run_a();
  run_b();
  if (runtime_seen_from_a() != runtime_seen_from_b()) {
    std::fprintf(stderr, "the program has two copies of the Coco runtime\n");
    return 1;
  }
  return 0;
}
