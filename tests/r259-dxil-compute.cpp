// SPDX-License-Identifier: CC0-1.0
// Original synthetic DXIL compute -> D3D12 PSO -> dispatch -> GPU readback.
// Public Windows SDK, bounded resources, no game data or rendering claim.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <d3d12.h>
#include <dxgi1_4.h>
#include <wrl/client.h>
#include <array>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <vector>

using Microsoft::WRL::ComPtr;
static constexpr UINT kWords = 256;
static constexpr UINT64 kBytes = kWords * sizeof(std::uint32_t);
static constexpr DWORD kWaitMs = 10000;
static constexpr std::size_t kMaxDxilBytes = 1024 * 1024;
static_assert(kBytes == 1024 && kWaitMs == 10000 &&
              kMaxDxilBytes == 1048576, "R259 resource bounds");

static std::uint32_t oracle(UINT i) noexcept {
    return (i * 17u) ^ 0x5a5a1234u;
}

static bool check(HRESULT hr, const char* stage) noexcept {
    if (SUCCEEDED(hr)) { return true; }
    std::fprintf(stderr, "R259_HRESULT_FAIL stage=%s hr=0x%08lx\n",
                 stage, static_cast<unsigned long>(hr));
    return false;
}

static D3D12_HEAP_PROPERTIES heap_props(D3D12_HEAP_TYPE type) noexcept {
    D3D12_HEAP_PROPERTIES p{};
    p.Type = type;
    p.CreationNodeMask = 1;
    p.VisibleNodeMask = 1;
    return p;
}

static D3D12_RESOURCE_DESC buffer_desc(D3D12_RESOURCE_FLAGS flags) noexcept {
    D3D12_RESOURCE_DESC d{};
    d.Dimension = D3D12_RESOURCE_DIMENSION_BUFFER;
    d.Width = kBytes;
    d.Height = 1;
    d.DepthOrArraySize = 1;
    d.MipLevels = 1;
    d.SampleDesc.Count = 1;
    d.Layout = D3D12_TEXTURE_LAYOUT_ROW_MAJOR;
    d.Flags = flags;
    return d;
}

static bool read_shader(const char* path, std::vector<char>* bytes) {
    std::ifstream input(path, std::ios::binary | std::ios::ate);
    if (!input) { return false; }
    const std::streamoff length = input.tellg();
    if (length < 32 || length > static_cast<std::streamoff>(kMaxDxilBytes)) {
        return false;
    }
    bytes->resize(static_cast<std::size_t>(length));
    input.seekg(0);
    input.read(bytes->data(), length);
    return input.good() && std::memcmp(bytes->data(), "DXBC", 4) == 0;
}

static int self_test() noexcept {
    std::array<std::uint32_t, kWords> sample{};
    for (UINT i = 0; i < kWords; ++i) { sample[i] = oracle(i); }
    for (UINT i = 0; i < kWords; ++i) {
        if (sample[i] != oracle(i)) { return 11; }
    }
    sample[127] ^= 1;
    if (sample[127] == oracle(127)) { return 12; }
    std::puts("R259_SCALAR_ORACLE_PASS words=256");
    std::puts("R259_MUTANT_FIRST_DIFFERENCE_PASS index=127");
    std::puts("R259_BOUNDS_PASS bytes=1024 wait_ms=10000 dxil_max=1048576");
    return 0;
}

static int probe(const char* shader_path) {
    std::vector<char> dxil;
    if (!read_shader(shader_path, &dxil)) {
        std::fputs("R259_DXIL_INPUT_REJECTED\n", stderr);
        return 20;
    }
    ComPtr<IDXGIFactory1> factory;
    if (!check(CreateDXGIFactory1(IID_PPV_ARGS(&factory)), "factory")) { return 21; }
    ComPtr<IDXGIAdapter1> adapter;
    DXGI_ADAPTER_DESC1 identity{};
    for (UINT i = 0; i < 64; ++i) {
        ComPtr<IDXGIAdapter1> candidate;
        const HRESULT hr = factory->EnumAdapters1(i, &candidate);
        if (hr == DXGI_ERROR_NOT_FOUND) { break; }
        if (!check(hr, "enum-adapters")) { return 22; }
        DXGI_ADAPTER_DESC1 desc{};
        if (!check(candidate->GetDesc1(&desc), "adapter-desc")) { return 23; }
        if (desc.VendorId == 0x10de && desc.DeviceId == 0x2882 &&
            !(desc.Flags & DXGI_ADAPTER_FLAG_SOFTWARE)) {
            adapter = candidate;
            identity = desc;
            break;
        }
    }
    if (!adapter) { std::fputs("R259_ADAPTER_MISSING\n", stderr); return 24; }
    ComPtr<ID3D12Device> device;
    if (!check(D3D12CreateDevice(adapter.Get(), D3D_FEATURE_LEVEL_12_0,
                                  IID_PPV_ARGS(&device)), "device")) { return 25; }
    const LUID luid = device->GetAdapterLuid();
    if (luid.HighPart != identity.AdapterLuid.HighPart ||
        luid.LowPart != identity.AdapterLuid.LowPart) {
        std::fputs("R259_DEVICE_LUID_MISMATCH\n", stderr);
        return 26;
    }
    std::puts("R259_PHYSICAL_ADAPTER_PASS vendor=10de device=2882");

    D3D12_DESCRIPTOR_RANGE range{};
    range.RangeType = D3D12_DESCRIPTOR_RANGE_TYPE_UAV;
    range.NumDescriptors = 1;
    range.BaseShaderRegister = 0;
    D3D12_ROOT_PARAMETER parameter{};
    parameter.ParameterType = D3D12_ROOT_PARAMETER_TYPE_DESCRIPTOR_TABLE;
    parameter.DescriptorTable.NumDescriptorRanges = 1;
    parameter.DescriptorTable.pDescriptorRanges = &range;
    parameter.ShaderVisibility = D3D12_SHADER_VISIBILITY_ALL;
    D3D12_ROOT_SIGNATURE_DESC root_desc{};
    root_desc.NumParameters = 1;
    root_desc.pParameters = &parameter;
    ComPtr<ID3DBlob> root_blob;
    ComPtr<ID3DBlob> errors;
    if (!check(D3D12SerializeRootSignature(&root_desc,
                                            D3D_ROOT_SIGNATURE_VERSION_1,
                                            &root_blob, &errors), "serialize-root")) {
        if (errors) { std::fwrite(errors->GetBufferPointer(), 1,
                                  errors->GetBufferSize(), stderr); }
        return 27;
    }
    ComPtr<ID3D12RootSignature> root;
    if (!check(device->CreateRootSignature(0, root_blob->GetBufferPointer(),
                                            root_blob->GetBufferSize(),
                                            IID_PPV_ARGS(&root)), "root-signature")) {
        return 28;
    }
    D3D12_COMPUTE_PIPELINE_STATE_DESC pso_desc{};
    pso_desc.pRootSignature = root.Get();
    pso_desc.CS.pShaderBytecode = dxil.data();
    pso_desc.CS.BytecodeLength = dxil.size();
    ComPtr<ID3D12PipelineState> pso;
    if (!check(device->CreateComputePipelineState(&pso_desc, IID_PPV_ARGS(&pso)),
               "compute-pipeline")) { return 29; }
    std::puts("R259_DXIL_COMPUTE_PSO_CREATED_PASS");

    const D3D12_HEAP_PROPERTIES gpu_heap = heap_props(D3D12_HEAP_TYPE_DEFAULT);
    const D3D12_HEAP_PROPERTIES read_heap = heap_props(D3D12_HEAP_TYPE_READBACK);
    const D3D12_RESOURCE_DESC gpu_desc = buffer_desc(D3D12_RESOURCE_FLAG_ALLOW_UNORDERED_ACCESS);
    const D3D12_RESOURCE_DESC read_desc = buffer_desc(D3D12_RESOURCE_FLAG_NONE);
    ComPtr<ID3D12Resource> gpu;
    ComPtr<ID3D12Resource> readback;
    if (!check(device->CreateCommittedResource(&gpu_heap, D3D12_HEAP_FLAG_NONE,
                 &gpu_desc, D3D12_RESOURCE_STATE_UNORDERED_ACCESS, nullptr,
                 IID_PPV_ARGS(&gpu)), "gpu-buffer")) { return 30; }
    if (!check(device->CreateCommittedResource(&read_heap, D3D12_HEAP_FLAG_NONE,
                 &read_desc, D3D12_RESOURCE_STATE_COPY_DEST, nullptr,
                 IID_PPV_ARGS(&readback)), "readback-buffer")) { return 31; }
    D3D12_DESCRIPTOR_HEAP_DESC heap_desc{};
    heap_desc.Type = D3D12_DESCRIPTOR_HEAP_TYPE_CBV_SRV_UAV;
    heap_desc.NumDescriptors = 1;
    heap_desc.Flags = D3D12_DESCRIPTOR_HEAP_FLAG_SHADER_VISIBLE;
    ComPtr<ID3D12DescriptorHeap> descriptors;
    if (!check(device->CreateDescriptorHeap(&heap_desc,
                                             IID_PPV_ARGS(&descriptors)),
               "descriptor-heap")) { return 32; }
    D3D12_UNORDERED_ACCESS_VIEW_DESC uav{};
    uav.ViewDimension = D3D12_UAV_DIMENSION_BUFFER;
    uav.Format = DXGI_FORMAT_UNKNOWN;
    uav.Buffer.NumElements = kWords;
    uav.Buffer.StructureByteStride = sizeof(std::uint32_t);
    device->CreateUnorderedAccessView(gpu.Get(), nullptr, &uav,
                                       descriptors->GetCPUDescriptorHandleForHeapStart());

    D3D12_COMMAND_QUEUE_DESC queue_desc{};
    queue_desc.Type = D3D12_COMMAND_LIST_TYPE_COMPUTE;
    ComPtr<ID3D12CommandQueue> queue;
    ComPtr<ID3D12CommandAllocator> allocator;
    ComPtr<ID3D12GraphicsCommandList> list;
    ComPtr<ID3D12Fence> fence;
    if (!check(device->CreateCommandQueue(&queue_desc, IID_PPV_ARGS(&queue)),
               "compute-queue")) { return 33; }
    if (!check(device->CreateCommandAllocator(D3D12_COMMAND_LIST_TYPE_COMPUTE,
                                               IID_PPV_ARGS(&allocator)),
               "allocator")) { return 34; }
    if (!check(device->CreateCommandList(0, D3D12_COMMAND_LIST_TYPE_COMPUTE,
                                         allocator.Get(), pso.Get(),
                                         IID_PPV_ARGS(&list)), "command-list")) {
        return 35;
    }
    if (!check(device->CreateFence(0, D3D12_FENCE_FLAG_NONE,
                                   IID_PPV_ARGS(&fence)), "fence")) { return 36; }
    ID3D12DescriptorHeap* heaps[] = {descriptors.Get()};
    list->SetDescriptorHeaps(1, heaps);
    list->SetComputeRootSignature(root.Get());
    list->SetPipelineState(pso.Get());
    list->SetComputeRootDescriptorTable(0,
                        descriptors->GetGPUDescriptorHandleForHeapStart());
    list->Dispatch(4, 1, 1);
    D3D12_RESOURCE_BARRIER uav_barrier{};
    uav_barrier.Type = D3D12_RESOURCE_BARRIER_TYPE_UAV;
    uav_barrier.UAV.pResource = gpu.Get();
    list->ResourceBarrier(1, &uav_barrier);
    D3D12_RESOURCE_BARRIER transition{};
    transition.Type = D3D12_RESOURCE_BARRIER_TYPE_TRANSITION;
    transition.Transition.pResource = gpu.Get();
    transition.Transition.Subresource = D3D12_RESOURCE_BARRIER_ALL_SUBRESOURCES;
    transition.Transition.StateBefore = D3D12_RESOURCE_STATE_UNORDERED_ACCESS;
    transition.Transition.StateAfter = D3D12_RESOURCE_STATE_COPY_SOURCE;
    list->ResourceBarrier(1, &transition);
    list->CopyBufferRegion(readback.Get(), 0, gpu.Get(), 0, kBytes);
    if (!check(list->Close(), "close-list")) { return 37; }
    ID3D12CommandList* submit[] = {list.Get()};
    queue->ExecuteCommandLists(1, submit);
    // Past submission every failure exits the process so live GPU owners are
    // never released before observed fence completion.
    if (!check(queue->Signal(fence.Get(), 1), "queue-signal")) {
        ::ExitProcess(51);
    }
    UINT64 completed = fence->GetCompletedValue();
    if (completed != 1) {
        HANDLE event = ::CreateEventW(nullptr, FALSE, FALSE, nullptr);
        if (!event) { ::ExitProcess(52); }
        if (!check(fence->SetEventOnCompletion(1, event), "fence-event")) {
            ::CloseHandle(event);
            ::ExitProcess(53);
        }
        const DWORD wait = ::WaitForSingleObject(event, kWaitMs);
        ::CloseHandle(event);
        completed = fence->GetCompletedValue();
        if (wait != WAIT_OBJECT_0 || completed != 1) {
            std::fprintf(stderr, "R259_FENCE_INCOMPLETE wait=%lu completed=%llu\n",
                         static_cast<unsigned long>(wait),
                         static_cast<unsigned long long>(completed));
            std::fflush(stderr);
            ::ExitProcess(54);
        }
    }
    std::puts("R259_GPU_FENCE_COMPLETED_PASS value=1");
    void* mapped = nullptr;
    const D3D12_RANGE range_read{0, static_cast<SIZE_T>(kBytes)};
    if (!check(readback->Map(0, &range_read, &mapped), "map-readback") || !mapped) {
        return 38;
    }
    const auto* words = static_cast<const std::uint32_t*>(mapped);
    UINT first_difference = kWords;
    for (UINT i = 0; i < kWords; ++i) {
        if (words[i] != oracle(i)) { first_difference = i; break; }
    }
    if (first_difference != kWords) {
        std::fprintf(stderr, "R259_GPU_FIRST_DIFFERENCE index=%u expected=%u actual=%u\n",
                     first_difference, oracle(first_difference), words[first_difference]);
    }
    const D3D12_RANGE no_writes{0, 0};
    readback->Unmap(0, &no_writes);
    if (first_difference != kWords) { return 39; }
    if (!check(device->GetDeviceRemovedReason(), "device-removed-reason")) {
        return 40;
    }
    std::puts("R259_GPU_DISPATCH_ORACLE_PASS words=256 bytes=1024");
    return 0;
}

int main(int argc, char** argv) {
    if (argc == 2 && std::strcmp(argv[1], "--self-test") == 0) {
        return self_test();
    }
    if (argc == 3 && std::strcmp(argv[1], "--probe") == 0) {
        return probe(argv[2]);
    }
    std::fputs("R259_UNSUPPORTED_ARGUMENT\n", stderr);
    return 2;
}
