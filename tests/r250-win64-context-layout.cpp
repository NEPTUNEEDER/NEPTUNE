// R250: compile-time Windows SDK oracle for the exact CONTEXT layout used
// by src/native_entry.rs. No guest code, GPU work, or title data.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <cstddef>
#include <cstdio>

static_assert(sizeof(void*) == 8, "R250_REQUIRES_WIN64");
static_assert(sizeof(CONTEXT) == 0x4d0, "R250_CONTEXT_SIZE_DRIFT");
static_assert(alignof(CONTEXT) == 16, "R250_CONTEXT_ALIGN_DRIFT");
static_assert(offsetof(CONTEXT, ContextFlags) == 0x30, "R250_CONTEXT_FLAGS_OFFSET_DRIFT");
static_assert(offsetof(CONTEXT, Rsp) == 0x98, "R250_CONTEXT_RSP_OFFSET_DRIFT");
static_assert(offsetof(CONTEXT, Rip) == 0xf8, "R250_CONTEXT_RIP_OFFSET_DRIFT");
static_assert(sizeof(RUNTIME_FUNCTION) == 12, "R250_RUNTIME_FUNCTION_SIZE_DRIFT");
static_assert((CONTEXT_AMD64 | CONTEXT_CONTROL | CONTEXT_INTEGER) == 0x00100003,
              "R250_CONTEXT_CONTROL_FLAGS_DRIFT");
#if defined(R250_MUTATED_CONTEXT_RSP)
static_assert(offsetof(CONTEXT, Rsp) == 0xa0,
              "R250_MUTATED_CONTEXT_OFFSET_MUST_FAIL");
#endif

int main() {
    CONTEXT context = {};
    context.ContextFlags = CONTEXT_AMD64 | CONTEXT_CONTROL | CONTEXT_INTEGER;
    if ((reinterpret_cast<std::size_t>(&context) & 15u) != 0 ||
        context.ContextFlags != 0x00100003) {
        return 2;
    }
    std::puts("R250_WIN64_CONTEXT_LAYOUT_PASS bytes=1232 flags=0x100003");
    return 0;
}
