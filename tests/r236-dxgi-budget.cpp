// R236 original read-only IDXGIAdapter3 budget probe, Windows x64.
// No GPU memory allocations, reservations, executable/game data, or legacy code.
// Build: MSVC /W4 /WX /std:c++17 dxgi.lib
#include <windows.h>
#include <dxgi1_4.h>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <limits>

static_assert(sizeof(DXGI_QUERY_VIDEO_MEMORY_INFO) == 4 * sizeof(UINT64),
              "R236 DXGI native ABI layout drift");

struct Derived {
    UINT64 headroom;
    bool over_budget;
};

static Derived derive(const DXGI_QUERY_VIDEO_MEMORY_INFO& info) noexcept {
    // DXGI documents that CurrentUsage may exceed Budget.
    const bool over = info.CurrentUsage > info.Budget;
    return {over ? 0 : info.Budget - info.CurrentUsage, over};
}

static int self_test() noexcept {
    DXGI_QUERY_VIDEO_MEMORY_INFO info{};
    info.Budget = 100;
    info.CurrentUsage = 90;
    info.AvailableForReservation = 8;
    info.CurrentReservation = 5;
    const DXGI_QUERY_VIDEO_MEMORY_INFO original = info;
    const Derived a = derive(info);
    if (a.headroom != 10 || a.over_budget) { return 21; }
    info.CurrentUsage = 110;
    const Derived b = derive(info);
    if (b.headroom != 0 || !b.over_budget) { return 22; }
    // A broken comparison (>= rather than >) must fail exactly at equality.
    info.CurrentUsage = 100;
    const Derived c = derive(info);
    if (c.headroom != 0 || c.over_budget) { return 23; }
    std::puts("R236_BUDGET_OVERAGE_MUTANT_REJECTED");

    // No overflow/wrap or unsigned underflow near UINT64_MAX.
    info.Budget = (std::numeric_limits<UINT64>::max)();
    info.CurrentUsage = 1;
    const Derived max_budget = derive(info);
    if (max_budget.headroom != (std::numeric_limits<UINT64>::max)() - 1 ||
        max_budget.over_budget) { return 24; }
    info.Budget = 1;
    info.CurrentUsage = (std::numeric_limits<UINT64>::max)();
    const Derived max_usage = derive(info);
    if (max_usage.headroom != 0 || !max_usage.over_budget) { return 25; }
    info.Budget = 0;
    info.CurrentUsage = 0;
    if (derive(info).headroom != 0 || derive(info).over_budget) { return 26; }
    std::puts("R236_UINT64_HEADROOM_BOUNDARY_PASS");

    // QueryVideoMemoryInfo returns four independent UINT64 quantities.
    // Reservation fields MUST be reported raw; they are not to be added
    // to CurrentUsage, subtracted from Budget, or silently normalized.
    if (original.AvailableForReservation != 8 ||
        original.CurrentReservation != 5 ||
        original.Budget != 100 || original.CurrentUsage != 90) { return 27; }
    if (derive(original).headroom != 10) { return 28; }
    std::puts("R236_RAW_SEGMENT_FIELDS_PASS");
    // Derived computations must not alter the provider's native four fields.
    const DXGI_QUERY_VIDEO_MEMORY_INFO before = info;
    const Derived read_only = derive(info);
    if (std::memcmp(&info, &before, sizeof(info)) != 0 ||
        read_only.headroom != 0 || read_only.over_budget) { return 29; }
    std::puts("R236_DERIVE_INPUT_UNCHANGED_PASS");
    return 0;
}

static void print_segment(unsigned adapter_index, const DXGI_ADAPTER_DESC1& desc,
                          const char* group,
                          const DXGI_QUERY_VIDEO_MEMORY_INFO& info) noexcept {
    const Derived d = derive(info);
    std::printf(
        "R236_DXGI_SEGMENT adapter_index=%u vendor_id=0x%04x device_id=0x%04x "
        "luid_high=0x%08x luid_low=0x%08x node=0 group=%s "
        "budget_bytes=%llu current_usage_bytes=%llu "
        "available_for_reservation_bytes=%llu current_reservation_bytes=%llu "
        "headroom_bytes=%llu over_budget=%u\n",
        adapter_index, desc.VendorId, desc.DeviceId,
        static_cast<unsigned>(desc.AdapterLuid.HighPart),
        static_cast<unsigned>(desc.AdapterLuid.LowPart), group,
        static_cast<unsigned long long>(info.Budget),
        static_cast<unsigned long long>(info.CurrentUsage),
        static_cast<unsigned long long>(info.AvailableForReservation),
        static_cast<unsigned long long>(info.CurrentReservation),
        static_cast<unsigned long long>(d.headroom),
        d.over_budget ? 1U : 0U);
}

static int probe_nvidia_4060() noexcept {
    IDXGIFactory1* factory = nullptr;
    HRESULT hr = CreateDXGIFactory1(IID_PPV_ARGS(&factory));
    if (FAILED(hr) || !factory) {
        std::fprintf(stderr, "R236_DXGI_FACTORY_FAILED hresult=0x%08lx\n",
                     static_cast<unsigned long>(hr));
        return 31;
    }
    bool found = false;
    bool queried = false;
    for (UINT index = 0; index < 64; ++index) {
        IDXGIAdapter1* adapter = nullptr;
        hr = factory->EnumAdapters1(index, &adapter);
        if (hr == DXGI_ERROR_NOT_FOUND) { break; }
        if (FAILED(hr) || !adapter) {
            std::fprintf(stderr, "R236_ENUM_FAILED index=%u hresult=0x%08lx\n",
                         index, static_cast<unsigned long>(hr));
            if (adapter) { adapter->Release(); }
            break;
        }
        DXGI_ADAPTER_DESC1 desc{};
        hr = adapter->GetDesc1(&desc);
        if (FAILED(hr)) {
            std::fprintf(stderr, "R236_GETDESC_FAILED hresult=0x%08lx\n",
                         static_cast<unsigned long>(hr));
            adapter->Release();
            break;
        }
        if (desc.VendorId != 0x10de || desc.DeviceId != 0x2882 ||
            (desc.Flags & DXGI_ADAPTER_FLAG_SOFTWARE)) {
            adapter->Release();
            continue;
        }
        found = true;
        IDXGIAdapter3* gpu = nullptr;
        hr = adapter->QueryInterface(IID_PPV_ARGS(&gpu));
        if (FAILED(hr) || !gpu) {
            std::fprintf(stderr, "R236_QUERYINTERFACE_FAILED hresult=0x%08lx\n",
                         static_cast<unsigned long>(hr));
            adapter->Release();
            break;
        }
        DXGI_QUERY_VIDEO_MEMORY_INFO local{};
        DXGI_QUERY_VIDEO_MEMORY_INFO non_local{};
        const HRESULT h1 = gpu->QueryVideoMemoryInfo(0, DXGI_MEMORY_SEGMENT_GROUP_LOCAL, &local);
        const HRESULT h2 = gpu->QueryVideoMemoryInfo(0, DXGI_MEMORY_SEGMENT_GROUP_NON_LOCAL, &non_local);
        if (SUCCEEDED(h1) && SUCCEEDED(h2)) {
            print_segment(index, desc, "local", local);
            print_segment(index, desc, "non_local", non_local);
            queried = true;
        } else {
            std::fprintf(stderr,
                         "R236_QUERY_FAILED local_hresult=0x%08lx non_local_hresult=0x%08lx\n",
                         static_cast<unsigned long>(h1), static_cast<unsigned long>(h2));
        }
        gpu->Release();
        adapter->Release();
        break; // One exact PCI vendor/device. Do not conflate another adapter.
    }
    factory->Release();
    if (!found) {
        std::fputs("R236_ADAPTER_10DE_2882_NOT_FOUND\n", stderr);
        return 32;
    }
    if (!queried) { return 33; }
    std::puts("R236_NATIVE_DXGI_COM_QUERY_PASS");
    return 0;
}

int main(int argc, char** argv) {
    if (argc != 2) {
        std::fputs("usage: r236-dxgi-budget.exe --self-test | --probe-nvidia-4060\n", stderr);
        return 2;
    }
    if (std::strcmp(argv[1], "--self-test") == 0) { return self_test(); }
    if (std::strcmp(argv[1], "--probe-nvidia-4060") == 0) { return probe_nvidia_4060(); }
    std::fputs("R236_UNSUPPORTED_MODE\n", stderr);
    return 2;
}
