#include "RunAMock.h"
#include "gmock/gmock.h"
#include "gtest/gtest.h"
#include "test/shared_library/a/probe.h"

using ::testing::Exactly;

TEST(SharedLibrary, Mocks) {
  RunABaseMock mock;
  EXPECT_CALL(mock, client_begin()).Times(Exactly(1));
  EXPECT_CALL(mock, client_stop()).Times(Exactly(1));
  mock.client_begin();
  mock.client_stop();
  run_a();
}
