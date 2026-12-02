// R240 original synthetic D3D12 buffer copy, GPU fence and resource lifetime probe.
// Synthetic 4096-byte buffers only. No title data, shader translation, residency APIs,
// graphics presentation or performance claims. Windows x64 MSVC /W4 /WX.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <dxgi1_4.h>
#include <d3d12.h>
#include <wrl/client.h>
#include <array>
#include <cstdint>
#include <cstdio>
#include <cstring>

using Microsoft::WRL::ComPtr;

static constexpr UINT64 kBytes = 4096;
static constexpr unsigned kIterations = 4;
static constexpr DWORD kWaitMilliseconds = 5000;
static_assert(kBytes > 0 && kBytes <= 65536, "R240 bounded allocation");

static unsigned char pattern(UINT64 i, unsigned iteration) noexcept {
    return static_cast<unsigned char>((i * 37U + iteration * 53U + 11U) & 0xffU);
}

static UINT64 first_difference(const unsigned char* got, unsigned iteration) noexcept {
    for (UINT64 i = 0; i < kBytes; ++i) {
        if (got[i] != pattern(i, iteration)) { return i; }
    }
    return kBytes;
}

static bool fence_ready(UINT64 completed, UINT64 target) noexcept {
    return completed != UINT64_MAX && completed >= target;
}

// R254: subtraction-only budget arithmetic. Never add potentially hostile
// DXGI usage or proposed allocation sizes to test for pressure.
static bool budget_headroom_allows(UINT64 budget, UINT64 used,
                                   UINT64 margin, UINT64 planned) noexcept {
    return planned != 0 && used <= budget &&
           margin <= budget - used &&
           planned <= budget - used - margin;
}

// Allocation info comes from the selected physical D3D12 device, not from
// raw buffer Width. Charge all three buffers against BOTH memory groups:
// this deliberately avoids assuming the upload/readback physical segment.
static bool checked_three_buffer_charge(UINT64 allocation, UINT64 alignment,
                                        UINT64* charge) noexcept {
    if (!charge || allocation < kBytes || alignment == 0 ||
        (alignment & (alignment - 1)) != 0 ||
        allocation % alignment != 0 ||
        allocation > UINT64_MAX / 3) {
        return false;
    }
    *charge = allocation * 3;
    return true;
}

enum class FenceOutcome : unsigned {
    ready, timeout, premature, removed, wait_failed, other
};

static FenceOutcome fence_outcome(DWORD wait, UINT64 completed,
                                  UINT64 target) noexcept {
    if (completed == UINT64_MAX) { return FenceOutcome::removed; }
    if (wait == WAIT_TIMEOUT) { return FenceOutcome::timeout; }
    if (wait == WAIT_FAILED) { return FenceOutcome::wait_failed; }
    if (wait != WAIT_OBJECT_0) { return FenceOutcome::other; }
    if (completed < target) { return FenceOutcome::premature; }
    return FenceOutcome::ready;
}

// This is shared by the real post-submit path and child-process injections.
// Never unwind the submitted COM owner scope if completion is uncertain.
static void require_fence_or_exit(DWORD wait, UINT64 completed, UINT64 target,
                                  const char* stage) noexcept {
    const FenceOutcome observed = fence_outcome(wait, completed, target);
    if (observed == FenceOutcome::ready) { return; }
    const char* reason = "unknown";
    switch (observed) {
    case FenceOutcome::timeout: reason = "timeout"; break;
    case FenceOutcome::premature: reason = "premature"; break;
    case FenceOutcome::removed: reason = "removed"; break;
    case FenceOutcome::wait_failed: reason = "wait-failed"; break;
    case FenceOutcome::other: reason = "unexpected"; break;
    case FenceOutcome::ready: break;
    }
    std::fprintf(stderr,
                 "R244_FENCE_FAIL_CLOSED case=%s outcome=%s wait=%lu "
                 "completed=%llu target=%llu\n",
                 stage, reason, static_cast<unsigned long>(wait),
                 static_cast<unsigned long long>(completed),
                 static_cast<unsigned long long>(target));
    std::fflush(stderr);
    ::ExitProcess(54); // OS teardown only; no normal in-flight COM destruction.
}

struct R244OwnerProbe {
    ~R244OwnerProbe() noexcept {
        std::fputs("R244_OWNER_DESTRUCTOR_RAN\n", stderr);
        std::fflush(stderr);
    }
};

static int injected_fence_probe(const char* mode) noexcept {
    // Native Windows process proof of fail-closed control flow. Never submit
    // D3D12 work here; this cannot induce a real GPU hang or device removal.
    R244OwnerProbe owner{};
    DWORD wait = WAIT_OBJECT_0;
    UINT64 completed = 0;
    const char* name = nullptr;
    if (std::strcmp(mode, "--inject-fence-timeout") == 0) {
        wait = WAIT_TIMEOUT;
        name = "timeout";
    } else if (std::strcmp(mode, "--inject-fence-premature") == 0) {
        name = "premature";
    } else if (std::strcmp(mode, "--inject-fence-removed") == 0) {
        completed = UINT64_MAX;
        name = "removed";
    } else if (std::strcmp(mode, "--inject-fence-wait-failed") == 0) {
        wait = WAIT_FAILED;
        name = "wait-failed";
    } else if (std::strcmp(mode, "--inject-fence-ready") == 0) {
        completed = 1;
        name = "ready";
    } else {
        return 2;
    }
    require_fence_or_exit(wait, completed, 1, name);
    std::puts("R244_INJECTED_READY_SAFE_RELEASE_PASS");
    return 0; // The R244OwnerProbe destructor must run on this path only.
}

static int synthetic_selftest() noexcept {
    std::array<unsigned char, kBytes> sample{};
    for (unsigned iteration = 1; iteration <= kIterations; ++iteration) {
        for (UINT64 i = 0; i < kBytes; ++i) {
            sample[static_cast<size_t>(i)] = pattern(i, iteration);
        }
        if (first_difference(sample.data(), iteration) != kBytes) { return 11; }
        sample[127] ^= 1;
        if (first_difference(sample.data(), iteration) != 127) { return 12; }
        sample[127] ^= 1;
        if (first_difference(sample.data(), iteration) != kBytes) { return 13; }
    }
    if (fence_ready(0, 1) || !fence_ready(1, 1) || !fence_ready(4, 2) ||
        fence_ready(UINT64_MAX, 1)) { return 14; }
    // R254 RED: current R240 GPU fixture observes DXGI budget only after
    // allocating buffers. Reject pressure and invalid allocation size before
    // the first CreateCommittedResource, using the same real admission helper.
    UINT64 total_charge = 0;
    if (!budget_headroom_allows(100, 20, 10, 70) ||
        budget_headroom_allows(100, 20, 10, 71) ||
        budget_headroom_allows(5, 6, 0, 1) ||
        budget_headroom_allows(7, 0, 8, 1) ||
        budget_headroom_allows(100, 20, 10, 0) ||
        budget_headroom_allows(0, 0, 0, 1) ||
        !budget_headroom_allows(UINT64_MAX, 0, 0, UINT64_MAX) ||
        budget_headroom_allows(UINT64_MAX, UINT64_MAX - 1, 1, 1)) {
        std::fputs("R254_BUDGET_SCALAR_FIRST_DIFFERENCE\n", stderr);
        return 15;
    }
    if (!checked_three_buffer_charge(65536, 65536, &total_charge) ||
        total_charge != 196608 ||
        checked_three_buffer_charge(0, 65536, &total_charge) ||
        checked_three_buffer_charge(4096, 65536, &total_charge) ||
        checked_three_buffer_charge(12345, 4096, &total_charge) ||
        checked_three_buffer_charge(UINT64_MAX, 65536, &total_charge) ||
        checked_three_buffer_charge(65536, 0, &total_charge)) {
        std::fputs("R254_ALLOCATION_INFO_FIRST_DIFFERENCE\n", stderr);
        return 16;
    }
    std::puts("R254_BUDGET_SCALAR_NEGATIVES_PASS cases=13");
    std::puts("R240_FENCE_REMOVAL_SENTINEL_REJECTED");
    std::puts("R240_FIRST_DIFFERENCE_MUTANT_REJECTED byte=127");
    std::puts("R240_SYNTHETIC_PATTERN_PASS iterations=4 bytes=4096");
    std::puts("R240_NATIVE_CPP_SELFTEST_PASS");
    return 0;
}

static bool check(HRESULT hr, const char* stage) noexcept {
    if (SUCCEEDED(hr)) { return true; }
    std::fprintf(stderr, "R240_HRESULT_FAIL stage=%s hr=0x%08lx\n",
                 stage, static_cast<unsigned long>(hr));
    return false;
}

static D3D12_RESOURCE_DESC buffer_desc() noexcept {
    D3D12_RESOURCE_DESC desc{};
    desc.Dimension = D3D12_RESOURCE_DIMENSION_BUFFER;
    desc.Width = kBytes;
    desc.Height = 1;
    desc.DepthOrArraySize = 1;
    desc.MipLevels = 1;
    desc.Format = DXGI_FORMAT_UNKNOWN;
    desc.SampleDesc.Count = 1;
    desc.Layout = D3D12_TEXTURE_LAYOUT_ROW_MAJOR;
    desc.Flags = D3D12_RESOURCE_FLAG_NONE;
    return desc;
}

static D3D12_HEAP_PROPERTIES heap_properties(D3D12_HEAP_TYPE type) noexcept {
    D3D12_HEAP_PROPERTIES props{};
    props.Type = type;
    props.CreationNodeMask = 1;
    props.VisibleNodeMask = 1;
    return props;
}

static bool budget_read(IDXGIAdapter3* adapter, const char* phase,
                        unsigned iteration) noexcept {
    DXGI_QUERY_VIDEO_MEMORY_INFO local{};
    DXGI_QUERY_VIDEO_MEMORY_INFO nonlocal{};
    const HRESULT l = adapter->QueryVideoMemoryInfo(
        0, DXGI_MEMORY_SEGMENT_GROUP_LOCAL, &local);
    const HRESULT n = adapter->QueryVideoMemoryInfo(
        0, DXGI_MEMORY_SEGMENT_GROUP_NON_LOCAL, &nonlocal);
    if (!check(l, "dxgi-local") || !check(n, "dxgi-nonlocal")) { return false; }
    std::printf("R240_DXGI_SAME_PROCESS phase=%s iteration=%u group=local "
                "budget=%llu usage=%llu available=%llu reservation=%llu\n",
                phase, iteration,
                static_cast<unsigned long long>(local.Budget),
                static_cast<unsigned long long>(local.CurrentUsage),
                static_cast<unsigned long long>(local.AvailableForReservation),
                static_cast<unsigned long long>(local.CurrentReservation));
    std::printf("R240_DXGI_SAME_PROCESS phase=%s iteration=%u group=non_local "
                "budget=%llu usage=%llu available=%llu reservation=%llu\n",
                phase, iteration,
                static_cast<unsigned long long>(nonlocal.Budget),
                static_cast<unsigned long long>(nonlocal.CurrentUsage),
                static_cast<unsigned long long>(nonlocal.AvailableForReservation),
                static_cast<unsigned long long>(nonlocal.CurrentReservation));
    return true;
}

// Same-process DXGI sampling BEFORE each of the three committed GPU buffers.
// This is a bounded admission estimate, not explicit MakeResident or eviction.
// A WDDM budget may change after this sample; no GPU memory guarantee is made.
static bool admit_before_gpu_buffers(ID3D12Device* device,
                                     IDXGIAdapter3* adapter,
                                     unsigned iteration) noexcept {
    const D3D12_RESOURCE_DESC desc = buffer_desc();
    const D3D12_RESOURCE_ALLOCATION_INFO info =
        device->GetResourceAllocationInfo(0, 1, &desc);
    UINT64 planned = 0;
    if (!checked_three_buffer_charge(info.SizeInBytes, info.Alignment, &planned)) {
        std::fputs("R254_ALLOCATION_INFO_INVALID_NO_GPU_BUFFER\n", stderr);
        return false;
    }
    DXGI_QUERY_VIDEO_MEMORY_INFO local{};
    DXGI_QUERY_VIDEO_MEMORY_INFO nonlocal{};
    if (!check(adapter->QueryVideoMemoryInfo(
                   0, DXGI_MEMORY_SEGMENT_GROUP_LOCAL, &local),
               "r254-dxgi-local") ||
        !check(adapter->QueryVideoMemoryInfo(
                   0, DXGI_MEMORY_SEGMENT_GROUP_NON_LOCAL, &nonlocal),
               "r254-dxgi-nonlocal")) {
        return false;
    }
    constexpr UINT64 kMargin = 8ULL * 1024 * 1024;
    if (!budget_headroom_allows(local.Budget, local.CurrentUsage,
                                kMargin, planned) ||
        !budget_headroom_allows(nonlocal.Budget, nonlocal.CurrentUsage,
                                kMargin, planned)) {
        std::fprintf(stderr,
                     "R254_BUDGET_PRESSURE_NO_GPU_BUFFER iteration=%u charge=%llu "
                     "local_budget=%llu local_usage=%llu "
                     "nonlocal_budget=%llu nonlocal_usage=%llu\n",
                     iteration, static_cast<unsigned long long>(planned),
                     static_cast<unsigned long long>(local.Budget),
                     static_cast<unsigned long long>(local.CurrentUsage),
                     static_cast<unsigned long long>(nonlocal.Budget),
                     static_cast<unsigned long long>(nonlocal.CurrentUsage));
        return false;
    }
    std::printf(
        "R254_DXGI_PREALLOCATION_ADMITTED iteration=%u aligned_buffer=%llu "
        "batch_charge=%llu margin_per_group=%llu "
        "local_budget=%llu local_usage=%llu "
        "nonlocal_budget=%llu nonlocal_usage=%llu\n",
        iteration, static_cast<unsigned long long>(info.SizeInBytes),
        static_cast<unsigned long long>(planned),
        static_cast<unsigned long long>(kMargin),
        static_cast<unsigned long long>(local.Budget),
        static_cast<unsigned long long>(local.CurrentUsage),
        static_cast<unsigned long long>(nonlocal.Budget),
        static_cast<unsigned long long>(nonlocal.CurrentUsage));
    return true;
}

static bool run_one(ID3D12Device* device, ID3D12CommandQueue* queue,
                    ID3D12Fence* fence, IDXGIAdapter3* adapter,
                    unsigned iteration) noexcept {
    const D3D12_RESOURCE_DESC desc = buffer_desc();
    if (!admit_before_gpu_buffers(device, adapter, iteration)) { return false; }
    const D3D12_HEAP_PROPERTIES up = heap_properties(D3D12_HEAP_TYPE_UPLOAD);
    const D3D12_HEAP_PROPERTIES gpu = heap_properties(D3D12_HEAP_TYPE_DEFAULT);
    const D3D12_HEAP_PROPERTIES down = heap_properties(D3D12_HEAP_TYPE_READBACK);

    ComPtr<ID3D12Resource> upload;
    ComPtr<ID3D12Resource> target;
    ComPtr<ID3D12Resource> readback;
    ComPtr<ID3D12CommandAllocator> allocator;
    ComPtr<ID3D12GraphicsCommandList> list;

    if (!check(device->CreateCommittedResource(
            &up, D3D12_HEAP_FLAG_NONE, &desc,
            D3D12_RESOURCE_STATE_GENERIC_READ, nullptr,
            IID_PPV_ARGS(&upload)), "resource-upload")) { return false; }
    if (!check(device->CreateCommittedResource(
            &gpu, D3D12_HEAP_FLAG_NONE, &desc,
            D3D12_RESOURCE_STATE_COPY_DEST, nullptr,
            IID_PPV_ARGS(&target)), "resource-default")) { return false; }
    if (!check(device->CreateCommittedResource(
            &down, D3D12_HEAP_FLAG_NONE, &desc,
            D3D12_RESOURCE_STATE_COPY_DEST, nullptr,
            IID_PPV_ARGS(&readback)), "resource-readback")) { return false; }
    if (!check(device->CreateCommandAllocator(
            D3D12_COMMAND_LIST_TYPE_DIRECT, IID_PPV_ARGS(&allocator)),
            "allocator")) { return false; }
    if (!check(device->CreateCommandList(
            0, D3D12_COMMAND_LIST_TYPE_DIRECT,
            allocator.Get(), nullptr, IID_PPV_ARGS(&list)),
            "command-list")) { return false; }

    std::array<unsigned char, kBytes> expected{};
    for (UINT64 i = 0; i < kBytes; ++i) {
        expected[static_cast<size_t>(i)] = pattern(i, iteration);
    }
    const D3D12_RANGE no_cpu_reads{0, 0};
    void* mapped = nullptr;
    if (!check(upload->Map(0, &no_cpu_reads, &mapped), "map-upload") || !mapped) {
        return false;
    }
    std::memcpy(mapped, expected.data(), static_cast<size_t>(kBytes));
    const D3D12_RANGE written{0, static_cast<SIZE_T>(kBytes)};
    upload->Unmap(0, &written);

    if (!budget_read(adapter, "live", iteration)) { return false; }
    list->CopyBufferRegion(target.Get(), 0, upload.Get(), 0, kBytes);
    D3D12_RESOURCE_BARRIER barrier{};
    barrier.Type = D3D12_RESOURCE_BARRIER_TYPE_TRANSITION;
    barrier.Transition.pResource = target.Get();
    barrier.Transition.Subresource = D3D12_RESOURCE_BARRIER_ALL_SUBRESOURCES;
    barrier.Transition.StateBefore = D3D12_RESOURCE_STATE_COPY_DEST;
    barrier.Transition.StateAfter = D3D12_RESOURCE_STATE_COPY_SOURCE;
    list->ResourceBarrier(1, &barrier);
    list->CopyBufferRegion(readback.Get(), 0, target.Get(), 0, kBytes);
    if (!check(list->Close(), "close-command-list")) { return false; }
    ID3D12CommandList* submit[] = {list.Get()};
    queue->ExecuteCommandLists(1, submit);
    const UINT64 target_fence = static_cast<UINT64>(iteration);
    // From here no resource may be freed until this GPU fence completes.
    if (!check(queue->Signal(fence, target_fence), "signal-queue")) {
        std::fputs("R240_UNCERTAIN_INFLIGHT_WORK_TERMINATE\n", stderr);
        ::ExitProcess(51); // OS owns teardown; do not destruct in-flight buffers.
    }
    DWORD wait_result = WAIT_OBJECT_0;
    UINT64 completed = fence->GetCompletedValue();
    if (!fence_ready(completed, target_fence)) {
        HANDLE event = ::CreateEventW(nullptr, FALSE, FALSE, nullptr);
        if (!event) {
            std::fputs("R240_CREATE_EVENT_FAIL\n", stderr);
            ::ExitProcess(52);
        }
        if (!check(fence->SetEventOnCompletion(target_fence, event),
                   "fence-event")) {
            ::CloseHandle(event);
            ::ExitProcess(53);
        }
        wait_result = ::WaitForSingleObject(event, kWaitMilliseconds);
        ::CloseHandle(event);
        completed = fence->GetCompletedValue();
    }
    // A signaled event is not proof of completion. Device removal signals
    // fences with UINT64_MAX; timeout or premature wake must not unwind.
    require_fence_or_exit(wait_result, completed, target_fence, "physical");
    std::printf("R240_GPU_FENCE_COMPLETED iteration=%u submitted=%llu completed=%llu\n",
                iteration, static_cast<unsigned long long>(target_fence),
                static_cast<unsigned long long>(completed));

    const D3D12_RANGE read_range{0, static_cast<SIZE_T>(kBytes)};
    if (!check(readback->Map(0, &read_range, &mapped), "map-readback") || !mapped) {
        return false;
    }
    const UINT64 diff = first_difference(static_cast<const unsigned char*>(mapped), iteration);
    if (diff != kBytes) {
        std::fprintf(stderr, "R240_GPU_COPY_FIRST_DIFFERENCE iteration=%u byte=%llu "
                     "expected=0x%02x actual=0x%02x\n",
                     iteration, static_cast<unsigned long long>(diff),
                     static_cast<unsigned>(pattern(diff, iteration)),
                     static_cast<unsigned>(static_cast<unsigned char*>(mapped)[diff]));
        readback->Unmap(0, &no_cpu_reads);
        return false;
    }
    std::array<unsigned char, kBytes> altered{};
    std::memcpy(altered.data(), mapped, static_cast<size_t>(kBytes));
    readback->Unmap(0, &no_cpu_reads);
    altered[127] ^= 1;
    if (first_difference(altered.data(), iteration) != 127) {
        std::fputs("R240_READBACK_MUTANT_ACCEPTED\n", stderr);
        return false;
    }
    std::printf("R240_GPU_READBACK_EXACT iteration=%u bytes=%llu\n",
                iteration, static_cast<unsigned long long>(kBytes));
    std::printf("R240_GPU_READBACK_MUTANT_REJECTED iteration=%u first_byte=127\n",
                iteration);
    // All resource and allocator owners leave scope *after* GPU fence completion.
    return true;
}

static int physical_probe() noexcept {
    ComPtr<IDXGIFactory1> factory;
    if (!check(CreateDXGIFactory1(IID_PPV_ARGS(&factory)), "dxgi-factory")) {
        return 31;
    }
    ComPtr<IDXGIAdapter1> selected;
    DXGI_ADAPTER_DESC1 identity{};
    for (UINT index = 0; index < 64; ++index) {
        ComPtr<IDXGIAdapter1> next;
        const HRESULT hr = factory->EnumAdapters1(index, &next);
        if (hr == DXGI_ERROR_NOT_FOUND) { break; }
        if (!check(hr, "adapter-enumeration")) { return 32; }
        DXGI_ADAPTER_DESC1 desc{};
        if (!check(next->GetDesc1(&desc), "adapter-desc")) { return 33; }
        if (desc.VendorId == 0x10de && desc.DeviceId == 0x2882 &&
            !(desc.Flags & DXGI_ADAPTER_FLAG_SOFTWARE)) {
            selected = next;
            identity = desc;
            break;
        }
    }
    if (!selected) {
        std::fputs("R240_ADAPTER_10DE_2882_NOT_FOUND\n", stderr);
        return 34;
    }
    ComPtr<IDXGIAdapter3> budget;
    if (!check(selected.As(&budget), "idxgi-adapter3")) { return 35; }
    ComPtr<ID3D12Device> device;
    if (!check(D3D12CreateDevice(selected.Get(), D3D_FEATURE_LEVEL_11_0,
                                IID_PPV_ARGS(&device)), "d3d12-device")) {
        return 36;
    }
    const LUID luid = device->GetAdapterLuid();
    if (luid.HighPart != identity.AdapterLuid.HighPart ||
        luid.LowPart != identity.AdapterLuid.LowPart) {
        std::fputs("R240_D3D12_DEVICE_LUID_MISMATCH\n", stderr);
        return 37;
    }
    D3D12_COMMAND_QUEUE_DESC q{};
    q.Type = D3D12_COMMAND_LIST_TYPE_DIRECT;
    ComPtr<ID3D12CommandQueue> queue;
    if (!check(device->CreateCommandQueue(&q, IID_PPV_ARGS(&queue)),
               "command-queue")) { return 38; }
    ComPtr<ID3D12Fence> fence;
    if (!check(device->CreateFence(0, D3D12_FENCE_FLAG_NONE,
                                  IID_PPV_ARGS(&fence)), "fence")) { return 39; }

    if (!budget_read(budget.Get(), "before", 0)) { return 40; }
    for (unsigned iteration = 1; iteration <= kIterations; ++iteration) {
        if (!run_one(device.Get(), queue.Get(), fence.Get(), budget.Get(), iteration)) {
            return 41;
        }
        // The D3D12 reference owners in run_one have been released only after
        // observed GPU completion; no exact WDDM usage delta is assumed.
        if (!budget_read(budget.Get(), "after_release", iteration)) { return 42; }
        std::printf("R240_GPU_RESOURCE_OWNERS_RELEASED iteration=%u\n", iteration);
    }
    if (!check(device->GetDeviceRemovedReason(), "device-not-removed")) { return 43; }
    std::printf("R240_PHYSICAL_D3D12_PASS adapter=10de:2882 loops=%u "
                "bytes_per_buffer=%llu gpu_copy_bytes=%llu\n",
                kIterations, static_cast<unsigned long long>(kBytes),
                static_cast<unsigned long long>(kBytes * kIterations));
    return 0;
}

int main(int argc, char** argv) {
    if (argc != 2) {
        std::fputs("R240_UNSUPPORTED_MODE\n", stderr);
        return 2;
    }
    if (std::strcmp(argv[1], "--self-test") == 0) {
        return synthetic_selftest();
    }
    if (std::strcmp(argv[1], "--probe-nvidia-4060") == 0) {
        return physical_probe();
    }
    if (std::strncmp(argv[1], "--inject-fence-", 15) == 0) {
        return injected_fence_probe(argv[1]);
    }
    std::fputs("R240_UNSUPPORTED_MODE\n", stderr);
    return 2;
}
