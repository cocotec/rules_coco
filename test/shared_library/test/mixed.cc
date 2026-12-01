#include <cstdio>

#include "test/shared_library/a/probe.h"
#include "test/shared_library/b/probe.h"

int main() {
  run_a();
  run_b();
  if (runtime_seen_from_a() == runtime_seen_from_b()) {
    std::fprintf(stderr, "libraries of two versions share one runtime\n");
    return 1;
  }
  return 0;
}
