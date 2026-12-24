#pragma once

void run_b();

// The runtime's logger singleton: the same for every library only with one copy of the runtime.
const void* runtime_seen_from_b();
