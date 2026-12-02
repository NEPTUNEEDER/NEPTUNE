/*
 * R236. Read-only DXGI video memory observation on actual Windows hardware.
 * Original source, public Windows SDK only. No D3D device, allocations,
 * reservations, command submission, readback or executable game content.
 *
 * The returned budgets/current usage belong to THIS process / adapter.
 * Neither corresponds to actual game memory consumption or GPU FPS.
 */
#define COBJMACROS
#include <windows.h>
#include <dxgi1_4.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>

#pragma comment(lib, "dxgi.lib")
#pragma comment(lib, "dxguid.lib")

static int r236_header_contract(void)
{
    /* Use runtime operands, not a constant if() expression: MSVC's
     * C4127 /W4 /WX treatment differs across native Windows toolchains. */
    size_t layout[5] = {
        sizeof(DXGI_QUERY_VIDEO_MEMORY_INFO),
        offsetof(DXGI_QUERY_VIDEO_MEMORY_INFO, Budget),
        offsetof(DXGI_QUERY_VIDEO_MEMORY_INFO, CurrentUsage),
        offsetof(DXGI_QUERY_VIDEO_MEMORY_INFO, AvailableForReservation),
        offsetof(DXGI_QUERY_VIDEO_MEMORY_INFO, CurrentReservation)
    };
    int groups[2] = {
        DXGI_MEMORY_SEGMENT_GROUP_LOCAL,
        DXGI_MEMORY_SEGMENT_GROUP_NON_LOCAL
    };
    if (layout[0] != 32 || layout[1] != 0 || layout[2] != 8 ||
        layout[3] != 16 || layout[4] != 24 ||
        groups[0] != 0 || groups[1] != 1) {
        fputs("R236_SDK_STRUCT_CONTRACT_FAIL\n", stderr);
        return 1;
    }
    puts("R236_SDK_STRUCT_CONTRACT_PASS fields=4 bytes=32 groups=0,1");
    return 0;
}

static void r236_print_segment(unsigned int adapter_index, const char *label,
                               const DXGI_QUERY_VIDEO_MEMORY_INFO *v)
{
    printf("R236_SEGMENT adapter=%u group=%s budget_bytes=%llu "
           "current_usage_bytes=%llu available_for_reservation_bytes=%llu "
           "current_reservation_bytes=%llu\n",
           adapter_index, label,
           (unsigned long long)v->Budget,
           (unsigned long long)v->CurrentUsage,
           (unsigned long long)v->AvailableForReservation,
           (unsigned long long)v->CurrentReservation);
}

static int r236_probe(void)
{
    IDXGIFactory1 *factory = NULL;
    HRESULT hr = CreateDXGIFactory1(&IID_IDXGIFactory1, (void **)&factory);
    unsigned int observed = 0, index;
    if (FAILED(hr) || !factory) {
        fprintf(stderr, "R236_FACTORY_FAILED HRESULT=0x%08lX\n",
                (unsigned long)(unsigned int)hr);
        return 1;
    }
    for (index = 0; index < 16; ++index) {
        IDXGIAdapter1 *adapter = NULL;
        IDXGIAdapter3 *adapter3 = NULL;
        DXGI_ADAPTER_DESC1 desc;
        DXGI_QUERY_VIDEO_MEMORY_INFO local;
        DXGI_QUERY_VIDEO_MEMORY_INFO nonlocal;
        HRESULT local_hr, nonlocal_hr;

        hr = IDXGIFactory1_EnumAdapters1(factory, index, &adapter);
        if (hr == DXGI_ERROR_NOT_FOUND) {
            break;
        }
        if (FAILED(hr) || !adapter) {
            fprintf(stderr, "R236_ENUM_FAILED index=%u HRESULT=0x%08lX\n",
                    index, (unsigned long)(unsigned int)hr);
            IDXGIFactory1_Release(factory);
            return 1;
        }
        ZeroMemory(&desc, sizeof(desc));
        hr = IDXGIAdapter1_GetDesc1(adapter, &desc);
        if (FAILED(hr)) {
            fprintf(stderr, "R236_DESC_FAILED index=%u HRESULT=0x%08lX\n",
                    index, (unsigned long)(unsigned int)hr);
            IDXGIAdapter1_Release(adapter);
            IDXGIFactory1_Release(factory);
            return 1;
        }
        if ((desc.Flags & DXGI_ADAPTER_FLAG_SOFTWARE) != 0) {
            printf("R236_SOFTWARE_ADAPTER_SKIPPED index=%u\n", index);
            IDXGIAdapter1_Release(adapter);
            continue;
        }
        hr = IDXGIAdapter1_QueryInterface(adapter, &IID_IDXGIAdapter3,
                                          (void **)&adapter3);
        if (FAILED(hr) || !adapter3) {
            fprintf(stderr, "R236_ADAPTER3_UNAVAILABLE index=%u HRESULT=0x%08lX\n",
                    index, (unsigned long)(unsigned int)hr);
            IDXGIAdapter1_Release(adapter);
            IDXGIFactory1_Release(factory);
            return 1;
        }
        ZeroMemory(&local, sizeof(local));
        ZeroMemory(&nonlocal, sizeof(nonlocal));
        local_hr = IDXGIAdapter3_QueryVideoMemoryInfo(
            adapter3, 0, DXGI_MEMORY_SEGMENT_GROUP_LOCAL, &local);
        nonlocal_hr = IDXGIAdapter3_QueryVideoMemoryInfo(
            adapter3, 0, DXGI_MEMORY_SEGMENT_GROUP_NON_LOCAL, &nonlocal);
        if (FAILED(local_hr) || FAILED(nonlocal_hr)) {
            fprintf(stderr, "R236_QUERY_FAILED index=%u local=0x%08lX "
                    "nonlocal=0x%08lX\n", index,
                    (unsigned long)(unsigned int)local_hr,
                    (unsigned long)(unsigned int)nonlocal_hr);
            IDXGIAdapter3_Release(adapter3);
            IDXGIAdapter1_Release(adapter);
            IDXGIFactory1_Release(factory);
            return 1;
        }
        printf("R236_ADAPTER index=%u vendor_id=0x%04X device_id=0x%04X "
               "dedicated_video_memory_bytes=%llu\n",
               index, desc.VendorId, desc.DeviceId,
               (unsigned long long)desc.DedicatedVideoMemory);
        r236_print_segment(index, "local", &local);
        r236_print_segment(index, "nonlocal", &nonlocal);
        ++observed;
        IDXGIAdapter3_Release(adapter3);
        IDXGIAdapter1_Release(adapter);
    }
    IDXGIFactory1_Release(factory);
    if (index == 16) {
        fputs("R236_ADAPTER_SCAN_LIMIT_REACHED limit=16\n", stderr);
        return 1;
    }
    if (observed == 0) {
        fputs("R236_NO_PHYSICAL_ADAPTER_QUERY\n", stderr);
        return 1;
    }
    printf("R236_READ_ONLY_DXGI_QUERY_PASS adapters=%u\n", observed);
    return 0;
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        fputs("R236_BAD_ARGUMENT expected=--selftest|--probe\n", stderr);
        return 2;
    }
    if (strcmp(argv[1], "--selftest") == 0) {
        return r236_header_contract();
    }
    if (strcmp(argv[1], "--probe") == 0) {
        if (r236_header_contract() != 0) {
            return 1;
        }
        return r236_probe();
    }
    fputs("R236_BAD_ARGUMENT expected=--selftest|--probe\n", stderr);
    return 2;
}
