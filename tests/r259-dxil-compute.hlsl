// SPDX-License-Identifier: CC0-1.0
RWStructuredBuffer<uint> result : register(u0);

[numthreads(64, 1, 1)]
void main(uint3 id : SV_DispatchThreadID)
{
    result[id.x] = (id.x * 17u) ^ 0x5a5a1234u;
}
