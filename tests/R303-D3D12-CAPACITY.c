/* R303 - original bounded physical RTX 4060 shader-visible CBV/SRV/UAV heap probe.
 * This program never loads a title, creates a GPU command queue, or submits a draw.
 * It creates one temporary descriptor heap at a time, then releases it.
 * Actual success and HRESULT are returned independently for each capacity.
 */
#define WIN32_LEAN_AND_MEAN
#define COBJMACROS
#include <windows.h>
#include <d3d12.h>
#include <dxgi1_4.h>
#include <stdio.h>
#include <string.h>

static const UINT sizes[] = {
    999999u, 1000000u, 1000001u, 1245184u, 1507328u, 2097152u
};
#define COUNT (sizeof sizes / sizeof sizes[0])

static int self_test(void) {
    D3D12_DESCRIPTOR_HEAP_DESC d;
    memset(&d, 0, sizeof d);
    /* ABI mismatches are compile failures, not constant-conditional runtime checks. */
    typedef char r303_descriptor_desc_must_be_16[(sizeof d == 16u) ? 1 : -1];
    typedef char r303_capacity_case_count_must_be_6[(COUNT == 6u) ? 1 : -1];
    if (sizes[0] != 999999u || sizes[1] != 1000000u ||
        sizes[2] != 1000001u || sizes[3] != 1245184u ||
        sizes[4] != sizes[3] + (1u << 18) ||
        sizes[5] != (1u << 21)) return 22;
    d.Type = D3D12_DESCRIPTOR_HEAP_TYPE_CBV_SRV_UAV;
    d.Flags = D3D12_DESCRIPTOR_HEAP_FLAG_SHADER_VISIBLE;
    d.NumDescriptors = sizes[3];
    if (d.NumDescriptors != 1245184u ||
        d.Flags != D3D12_DESCRIPTOR_HEAP_FLAG_SHADER_VISIBLE ||
        d.Type != D3D12_DESCRIPTOR_HEAP_TYPE_CBV_SRV_UAV) return 23;
    puts("R303_SCALAR_COUNTS_AND_ABI_PASS");
    return 0;
}

static int probe(void) {
    IDXGIFactory1 *factory = NULL;
    IDXGIAdapter1 *adapter = NULL;
    ID3D12Device *device = NULL;
    DXGI_ADAPTER_DESC1 found;
    D3D12_FEATURE_DATA_D3D12_OPTIONS opts;
    HRESULT hr;
    UINT i;
    size_t j;
    int found_card = 0;

    memset(&found, 0, sizeof found);
    hr = CreateDXGIFactory1(&IID_IDXGIFactory1, (void **)&factory);
    if (FAILED(hr) || !factory) {
        printf("R303_FACTORY_FAIL hr=0x%08lX\n", (unsigned long)hr);
        return 61;
    }
    for (i = 0u; i < 64u; ++i) {
        IDXGIAdapter1 *candidate = NULL;
        DXGI_ADAPTER_DESC1 desc;
        memset(&desc, 0, sizeof desc);
        hr = IDXGIFactory1_EnumAdapters1(factory, i, &candidate);
        if (hr == DXGI_ERROR_NOT_FOUND) break;
        if (FAILED(hr) || !candidate) {
            printf("R303_ENUM_FAIL hr=0x%08lX\n", (unsigned long)hr);
            IDXGIFactory1_Release(factory);
            return 62;
        }
        hr = IDXGIAdapter1_GetDesc1(candidate, &desc);
        if (FAILED(hr)) {
            IDXGIAdapter1_Release(candidate);
            IDXGIFactory1_Release(factory);
            return 63;
        }
        if (desc.VendorId == 0x10deu && desc.DeviceId == 0x2882u &&
            !(desc.Flags & DXGI_ADAPTER_FLAG_SOFTWARE)) {
            adapter = candidate;
            found = desc;
            found_card = 1;
            break;
        }
        IDXGIAdapter1_Release(candidate);
    }
    if (!found_card) {
        puts("R303_RTX4060_MISSING");
        IDXGIFactory1_Release(factory);
        return 64;
    }
    hr = D3D12CreateDevice((IUnknown *)adapter, D3D_FEATURE_LEVEL_12_0,
                           &IID_ID3D12Device, (void **)&device);
    if (FAILED(hr) || !device) {
        printf("R303_DEVICE_FAIL hr=0x%08lX\n", (unsigned long)hr);
        IDXGIAdapter1_Release(adapter);
        IDXGIFactory1_Release(factory);
        return 65;
    }
    memset(&opts, 0, sizeof opts);
    hr = ID3D12Device_CheckFeatureSupport(device,
                D3D12_FEATURE_D3D12_OPTIONS, &opts, (UINT)sizeof opts);
    if (FAILED(hr)) {
        printf("R303_FEATURE_QUERY_FAIL hr=0x%08lX\n", (unsigned long)hr);
        ID3D12Device_Release(device);
        IDXGIAdapter1_Release(adapter);
        IDXGIFactory1_Release(factory);
        return 66;
    }
    printf("R303_ADAPTER vendor=%04X device=%04X tier=%u\n",
           found.VendorId, found.DeviceId, (unsigned int)opts.ResourceBindingTier);
    for (j = 0; j < COUNT; ++j) {
        D3D12_DESCRIPTOR_HEAP_DESC d;
        ID3D12DescriptorHeap *heap = NULL;
        memset(&d, 0, sizeof d);
        d.Type = D3D12_DESCRIPTOR_HEAP_TYPE_CBV_SRV_UAV;
        d.Flags = D3D12_DESCRIPTOR_HEAP_FLAG_SHADER_VISIBLE;
        d.NumDescriptors = sizes[j];
        hr = ID3D12Device_CreateDescriptorHeap(device, &d,
                 &IID_ID3D12DescriptorHeap, (void **)&heap);
        printf("R303_HEAP count=%u hr=0x%08lX ok=%u\n", sizes[j],
              (unsigned long)hr, (unsigned int)(SUCCEEDED(hr) && heap != NULL));
        if (heap) ID3D12DescriptorHeap_Release(heap);
    }
    ID3D12Device_Release(device);
    IDXGIAdapter1_Release(adapter);
    IDXGIFactory1_Release(factory);
    puts("R303_PROBE_COMPLETE_NO_GPU_SUBMISSION");
    return 0;
}

int main(int argc, char **argv) {
    if (argc == 2 && strcmp(argv[1], "--self-test") == 0) return self_test();
    if (argc == 2 && strcmp(argv[1], "--probe-rtx4060") == 0) return probe();
    fputs("R303_UNSUPPORTED_MODE\n", stderr);
    return 2;
}
